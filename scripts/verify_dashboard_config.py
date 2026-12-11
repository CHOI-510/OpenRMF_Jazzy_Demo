#!/usr/bin/env python3
"""Verify the browser-served Dashboard bundle contains the configured URLs."""

import re
import sys
from urllib.parse import urljoin
from urllib.request import urlopen


def main() -> int:
    if len(sys.argv) != 4:
        print("usage: verify_dashboard_config.py DASHBOARD_URL API_URL TRAJECTORY_URL", file=sys.stderr)
        return 2
    dashboard_url, api_url, trajectory_url = sys.argv[1:]
    with urlopen(dashboard_url, timeout=5) as response:
        html = response.read().decode("utf-8")
    match = re.search(r'<script[^>]+src="([^"]+\.js(?:\?[^\"]*)?)"', html)
    if not match:
        raise SystemExit("Dashboard HTML did not reference a JavaScript bundle")
    bundle_url = urljoin(dashboard_url, match.group(1))
    with urlopen(bundle_url, timeout=10) as response:
        bundle = response.read().decode("utf-8")
    for label, expected in (("API", api_url), ("trajectory", trajectory_url)):
        if expected not in bundle:
            raise SystemExit(f"Browser bundle does not contain the configured {label} URL: {expected}")
    for old in ("http://localhost:8000", "http://localhost:8006"):
        if old in bundle:
            raise SystemExit(f"Browser bundle still contains the upstream default URL: {old}")
    print(f"PASS: browser-served bundle {bundle_url} uses API {api_url}")
    print(f"PASS: browser-served bundle uses trajectory server {trajectory_url}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
