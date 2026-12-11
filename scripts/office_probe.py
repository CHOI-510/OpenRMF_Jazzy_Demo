#!/usr/bin/env python3
"""Submit official Office tasks and correlate ROS evidence with the accepted IDs."""
import argparse
import ast
import json
import math
import os
import queue
import signal
import socket
import subprocess
import threading
import time
from contextlib import contextmanager
from pathlib import Path
from tempfile import TemporaryFile

import rclpy
import uvicorn
from rclpy.qos import qos_profile_sensor_data
from rmf_dispenser_msgs.msg import DispenserResult
from rmf_fleet_msgs.msg import FleetState, RobotState
from rmf_ingestor_msgs.msg import IngestorResult
from rosgraph_msgs.msg import Clock


TASKS = {
    'patrol': ['dispatch_patrol', '-p', 'coe', 'lounge', '-n', '1'],
    'delivery': ['dispatch_delivery', '-p', 'pantry', '-ph', 'coke_dispenser',
                 '-d', 'hardware_2', '-dh', 'coke_ingestor'],
}
ROBOTS = {'tinyRobot1', 'tinyRobot2'}
TERMINAL = {'completed', 'failed', 'canceled', 'killed'}


@contextmanager
def run_office(log_dir, fleet_config, trajectory_port):
    updates = queue.SimpleQueue()

    async def receive(scope, receive, send):
        if scope['type'] != 'websocket':
            return
        await receive()
        await send({'type': 'websocket.accept'})
        while True:
            event = await receive()
            if event['type'] == 'websocket.disconnect':
                return
            value = event.get('text') or event.get('bytes')
            if value:
                update = json.loads(value)
                if update.get('type') == 'task_state_update':
                    updates.put(update['data'])

    with socket.socket() as listener, (log_dir / 'launch.log').open('w') as launch_log:
        listener.bind(('127.0.0.1', 0))
        port = listener.getsockname()[1]
        server = uvicorn.Server(uvicorn.Config(receive, ws='wsproto', lifespan='off', log_level='warning'))
        worker = threading.Thread(target=server.run, kwargs={'sockets': [listener]}, daemon=True)
        worker.start()
        with subprocess.Popen([
            'ros2', 'launch', str(Path(__file__).resolve().parents[1] / 'demos/office/office.launch.xml'),
            'headless:=true', f'fleet_config_file:={fleet_config}',
            f'trajectory_port:={trajectory_port}',
            f'server_uri:=ws://127.0.0.1:{port}/_internal',
        ], stdout=launch_log, stderr=subprocess.STDOUT, start_new_session=True) as launch:
            try:
                yield launch, updates
            finally:
                if launch.poll() is None:
                    # Ask ros2 launch to orchestrate node shutdown. Signalling
                    # the whole process group races Gazebo plugin teardown
                    # against ROS context shutdown.
                    try:
                        subprocess.run([
                            'gz', 'service', '-s', '/world/sim_world/control',
                            '--reqtype', 'gz.msgs.WorldControl',
                            '--reptype', 'gz.msgs.Boolean', '--timeout', '2500',
                            '--req', 'pause: true',
                        ], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                           timeout=3, env=os.environ.copy())
                    except (OSError, subprocess.SubprocessError):
                        print('Notice: Gazebo pause request failed before validation shutdown')
                    launch.send_signal(signal.SIGINT)
                    try:
                        launch.wait(timeout=25)
                    except subprocess.TimeoutExpired:
                        os.killpg(launch.pid, signal.SIGTERM)
                        try:
                            launch.wait(timeout=5)
                        except subprocess.TimeoutExpired:
                            os.killpg(launch.pid, signal.SIGKILL)
                            launch.wait(timeout=5)
                server.should_exit = True
                worker.join(timeout=5)


class OfficeProbe:
    def __init__(self, node, launch, updates, log_dir):
        self.node = node
        self.launch = launch
        self.updates = updates
        self.log_dir = log_dir
        self.clock_first = self.clock_last = None
        self.robots = {}
        self.raw_robots = set()
        self.states = {}
        self.samples = {}
        self.facilities = {}
        for message, topic, callback in (
            (Clock, '/clock', self.on_clock),
            (FleetState, '/fleet_states', self.on_fleet),
            (RobotState, '/robot_state', lambda msg: self.raw_robots.add(msg.name)),
            (DispenserResult, '/dispenser_results', self.on_facility),
            (IngestorResult, '/ingestor_results', self.on_facility),
        ):
            node.create_subscription(message, topic, callback, qos_profile_sensor_data)

    def on_clock(self, msg):
        self.clock_last = msg.clock.sec * 1_000_000_000 + msg.clock.nanosec
        if self.clock_first is None:
            self.clock_first = self.clock_last

    def on_fleet(self, msg):
        if msg.name != 'tinyRobot':
            return
        for robot in msg.robots:
            pose = (robot.location.x, robot.location.y)
            stamp = (robot.location.t.sec, robot.location.t.nanosec)
            self.robots[robot.name] = (pose, robot.battery_percent, stamp)
            self.samples.setdefault(robot.name, []).append((time.monotonic(), pose))

    def update(self, task_id, status, robot):
        previous, previous_robot = self.states.get(task_id, ('', ''))
        status = previous if previous in TERMINAL else status
        state = (status, robot or previous_robot)
        if self.states.get(task_id) != state:
            print(f'task={task_id} status={state[0]} robot={state[1]}')
            self.states[task_id] = state

    def on_facility(self, msg):
        result = (msg.source_guid, msg.request_guid, msg.status)
        if result not in self.facilities:
            self.facilities[result] = time.monotonic()
            print(f'facility={result[0]} request={result[1]} status={result[2]}')

    def wait_for(self, condition, seconds, label):
        end = time.monotonic() + seconds
        while rclpy.ok() and time.monotonic() < end:
            rclpy.spin_once(self.node, timeout_sec=0.15)
            if self.launch.poll() is not None:
                raise RuntimeError(f'Office launch stopped with code {self.launch.returncode}')
            while not self.updates.empty():
                state = self.updates.get_nowait()
                self.update(state['booking']['id'], state.get('status', ''),
                            (state.get('assigned_to') or {}).get('name', ''))
            if condition():
                return
        raise RuntimeError(f'timed out waiting for {label}')

    def ready(self):
        self.wait_for(lambda: (
            self.clock_first is not None and self.clock_last > self.clock_first
            and ROBOTS <= self.robots.keys() and ROBOTS <= self.raw_robots
        ), 75, 'advancing /clock and state from both Office robots')
        required = {'rmf_traffic_schedule_primary', 'rmf_dispatcher_node', 'ros_gz_bridge',
                    'tinyRobot_fleet_adapter', 'tinyRobot_fleet_manager'}
        self.wait_for(lambda: required <= set(self.node.get_node_names()), 10, 'Office nodes')
        nodes = sorted(self.node.get_node_names())
        print(f'clock_ns={self.clock_first}->{self.clock_last} robots={self.robots}')
        print(f'nodes={nodes}')
        names = [name for name, types in self.node.get_topic_names_and_types()]
        (self.log_dir / 'graph.json').write_text(json.dumps(
            {'clock_first_ns': self.clock_first, 'clock_last_ns': self.clock_last,
             'robots': self.robots, 'nodes': nodes, 'topics': sorted(names)}, indent=2))
        with (self.log_dir / 'gazebo-models.log').open('w') as output:
            subprocess.run(['gz', 'model', '--list'], stdout=output, stderr=subprocess.STDOUT, timeout=10, check=True)

    def run_task(self, kind, log_dir, seconds):
        start = time.monotonic()
        before = {name: value[0] for name, value in self.robots.items()}
        command = ['ros2', 'run', 'rmf_demos_tasks', *TASKS[kind], '--use_sim_time']
        with TemporaryFile(mode='w+t') as output, subprocess.Popen(
            command, stdout=output, stderr=subprocess.STDOUT,
        ) as child:
            try:
                self.wait_for(lambda: child.poll() is not None, 45, f'{kind} response')
            finally:
                if child.poll() is None:
                    child.terminate()
                    child.wait(timeout=5)
                output.seek(0)
                response_output = output.read()
                (log_dir / f'{kind}.log').write_text(response_output)
        marker = 'Got response:\n'
        if child.returncode or marker not in response_output:
            raise RuntimeError(f'{kind} did not receive an official response')
        response = ast.literal_eval(response_output.split(marker, 1)[1].splitlines()[0])
        if not response.get('success'):
            raise RuntimeError(f'{kind} rejected: {response}')
        task_id = response['state']['booking']['id']
        print(f'accepted kind={kind} id={task_id}')
        self.wait_for(lambda: (
            self.states.get(task_id, ('', ''))[0] in TERMINAL
            and bool(self.states[task_id][1])
        ), seconds, f'{kind} terminal state and robot assignment')
        status, robot = self.states[task_id]
        movement = [(math.dist(before[robot], p), p) for t, p in self.samples[robot] if t >= start]
        displacement, furthest = max(movement, default=(0.0, before[robot]))
        evidence = {'task_id': task_id, 'robot': robot, 'status': status, 'start': before[robot],
                    'furthest': furthest, 'final': self.robots[robot][0], 'displacement_m': displacement}
        print(f'{kind} {json.dumps(evidence)}')
        (log_dir / f'{kind}.json').write_text(json.dumps(evidence, indent=2))
        if status != 'completed' or displacement <= 0.5:
            raise RuntimeError(f'{kind} did not meet completion and movement criteria')
        if kind == 'delivery':
            self.wait_for(lambda: {'coke_dispenser', 'coke_ingestor'} <= {
                name for (name, guid, status), stamp in self.facilities.items()
                if stamp >= start and guid == task_id and status == 1
            }, 5, 'successful dispenser and ingestor results')
            evidence['facilities'] = [result for result, stamp in self.facilities.items()
                                      if stamp >= start and result[1] == task_id]
            (log_dir / f'{kind}.json').write_text(json.dumps(evidence, indent=2))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--log-dir', type=Path, required=True)
    parser.add_argument('--task-timeout', type=int, default=180)
    parser.add_argument('--fleet-config', type=Path, required=True)
    parser.add_argument('--trajectory-port', type=int, required=True)
    args = parser.parse_args()
    if args.task_timeout < 1:
        parser.error('--task-timeout must be positive')
    args.log_dir.mkdir(parents=True, exist_ok=True)
    rclpy.init()
    node = rclpy.create_node('office_demo_validation')
    try:
        with run_office(args.log_dir, args.fleet_config, args.trajectory_port) as (launch, updates):
            probe = OfficeProbe(node, launch, updates, args.log_dir)
            probe.ready()
            for kind in TASKS:
                probe.run_task(kind, args.log_dir, args.task_timeout)
        return 0
    except (RuntimeError, subprocess.SubprocessError, OSError, ValueError) as error:
        print(f'FAIL: {error}')
        return 1
    finally:
        node.destroy_node()
        rclpy.try_shutdown()


if __name__ == '__main__':
    raise SystemExit(main())
