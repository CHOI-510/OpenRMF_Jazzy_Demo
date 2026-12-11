#!/usr/bin/env python3
"""Copy pinned Office fleet config and change only its Fleet Manager port."""
import re
import sys
from pathlib import Path


def main() -> int:
    if len(sys.argv) != 4:
        print('usage: configure_office_fleet.py SOURCE TARGET PORT', file=sys.stderr)
        return 2
    source, target = Path(sys.argv[1]), Path(sys.argv[2])
    port = sys.argv[3]
    if not port.isdecimal() or not 1024 <= int(port) <= 65535:
        print('Fleet Manager port must be 1024–65535', file=sys.stderr)
        return 2
    text = source.read_text()
    text, count = re.subn(r'(?m)^(\s*port:\s*)22011(\s*(?:#.*)?)$', rf'\g<1>{port}\2', text)
    if count != 1:
        print(f'Expected one upstream Office fleet_manager port 22011, found {count}', file=sys.stderr)
        return 1
    target.write_text(text)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
