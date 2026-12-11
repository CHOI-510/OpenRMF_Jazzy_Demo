#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

# Keep RMF_WEB_API_PORT coupled to the browser-facing URL passed to Docker.
grep -Fq 'api_url="http://localhost:$api_port"' "$root/scripts/rmf_web.sh"
grep -Fq -- '-e RMF_SERVER_URL="$api_url"' "$root/scripts/rmf_web.sh"

mkdir -p "$tmp/dashboard/assets"
printf '%s\n' 'const c={apiServerUrl:"http://localhost:8000",trajectoryServerUrl:"http://localhost:8006"};' \
  > "$tmp/dashboard/assets/index-test.js"
printf '%s\n' '<script type="module" src="/assets/index-test.js"></script>' > "$tmp/index.html.template"

DASHBOARD_DIR="$tmp/dashboard" \
INDEX_TEMPLATE="$tmp/index.html.template" \
RMF_SERVER_URL=http://localhost:18080 \
TRAJECTORY_SERVER_URL=ws://localhost:8006 \
RMF_DASHBOARD_CONFIG_ONLY=1 \
  sh "$root/scripts/rmf_web_dashboard_entrypoint.sh" >/dev/null

grep -Fq 'apiServerUrl:"http://localhost:18080"' "$tmp/dashboard/assets/index-test.js"
grep -Fq 'trajectoryServerUrl:"ws://localhost:8006"' "$tmp/dashboard/assets/index-test.js"
! grep -Fq 'http://localhost:8000' "$tmp/dashboard/assets/index-test.js"
! grep -Fq 'http://localhost:8006' "$tmp/dashboard/assets/index-test.js"
grep -Eq 'src="/assets/index-test\.js\?rmf_config=[0-9]+"' "$tmp/index.html.template"

# A changed API port must also alter the browser bundle on the next container.
printf '%s\n' 'const c={apiServerUrl:"http://localhost:8000",trajectoryServerUrl:"http://localhost:8006"};' \
  > "$tmp/dashboard/assets/index-test.js"
DASHBOARD_DIR="$tmp/dashboard" \
INDEX_TEMPLATE="$tmp/index.html.template" \
RMF_SERVER_URL=http://localhost:18222 \
TRAJECTORY_SERVER_URL=ws://localhost:8006 \
RMF_DASHBOARD_CONFIG_ONLY=1 \
  sh "$root/scripts/rmf_web_dashboard_entrypoint.sh" >/dev/null
grep -Fq 'apiServerUrl:"http://localhost:18222"' "$tmp/dashboard/assets/index-test.js"
grep -Eq 'src="/assets/index-test\.js\?rmf_config=[0-9]+"' "$tmp/index.html.template"

printf 'PASS: Dashboard bundle uses the configured API and trajectory URLs, including a changed API port\n'
