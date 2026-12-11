#!/usr/bin/env python3
"""Forward terminal shutdown to ros2 launch so it can stop its children."""
import os
import signal
import subprocess
import sys
import time


def main() -> int:
    if len(sys.argv) < 2:
        print('Usage: launch_supervisor.py COMMAND [ARG ...]', file=sys.stderr)
        return 2
    child = subprocess.Popen(sys.argv[1:], start_new_session=True)
    requested = []

    def forward(signum, _frame):
        if requested:
            return
        requested.append((signum, time.monotonic()))
        # Stop simulation updates before ROS context shutdown. The Office
        # Slotcar plugin calls into rclcpp from Gazebo's update loop.
        if os.environ.get('GZ_PARTITION'):
            try:
                subprocess.run([
                    'gz', 'service', '-s', '/world/sim_world/control',
                    '--reqtype', 'gz.msgs.WorldControl',
                    '--reptype', 'gz.msgs.Boolean', '--timeout', '2500',
                    '--req', 'pause: true',
                ], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                   timeout=3, env=os.environ.copy())
            except (OSError, subprocess.SubprocessError):
                print('Notice: Gazebo pause request failed; forwarding shutdown to ros2 launch.', file=sys.stderr)
        try:
            child.send_signal(signum)
        except ProcessLookupError:
            pass

    signal.signal(signal.SIGINT, forward)
    signal.signal(signal.SIGTERM, forward)
    while child.poll() is None:
        if requested:
            elapsed = time.monotonic() - requested[0][1]
            if elapsed > 25:
                try:
                    os.killpg(child.pid, signal.SIGTERM)
                except ProcessLookupError:
                    pass
            if elapsed > 30:
                try:
                    os.killpg(child.pid, signal.SIGKILL)
                except ProcessLookupError:
                    pass
        time.sleep(0.1)
    return child.returncode if child.returncode >= 0 else 128 - child.returncode


if __name__ == '__main__':
    raise SystemExit(main())
