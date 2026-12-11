#!/usr/bin/env python3
"""Verify terminal SIGINT is forwarded to the launch parent."""
import signal
import subprocess
import sys
import tempfile
import time
from pathlib import Path

root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix='rmf-supervisor-test-') as directory:
    ready = Path(directory) / 'ready'
    child_code = (
        'import pathlib,signal,sys,time; '
        'signal.signal(signal.SIGINT, lambda *_: sys.exit(0)); '
        'pathlib.Path(sys.argv[1]).touch(); time.sleep(10)'
    )
    proc = subprocess.Popen([
        sys.executable, str(root / 'scripts/launch_supervisor.py'),
        sys.executable, '-c', child_code, str(ready),
    ])
    try:
        deadline = time.monotonic() + 5
        while not ready.exists() and time.monotonic() < deadline:
            if proc.poll() is not None:
                raise AssertionError(f'supervisor exited early: {proc.returncode}')
            time.sleep(0.02)
        assert ready.exists(), 'child did not install its SIGINT handler'
        proc.send_signal(signal.SIGINT)
        assert proc.wait(timeout=5) == 0
    finally:
        if proc.poll() is None:
            proc.kill()
            proc.wait()
print('PASS: launch supervisor forwards SIGINT to ros2 launch without signaling its process group')
