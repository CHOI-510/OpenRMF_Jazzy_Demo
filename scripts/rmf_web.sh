#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
versions="$root/config/versions.yaml"
action=${1:-help}
api_port=${RMF_WEB_API_PORT:-18080}
domain=${RMF_ROS_DOMAIN_ID:-142}
rmw=${RMF_RMW_IMPLEMENTATION:-rmw_cyclonedds_cpp}
api_name=openrmf-jazzy-web-api
dashboard_name=openrmf-jazzy-web-dashboard
api_url="http://localhost:$api_port"
api_bind_url="http://127.0.0.1:$api_port"
trajectory_url=ws://localhost:8006

usage() {
  cat <<'HELP'
Usage: scripts/rmf_web.sh up|dashboard-restart|down|status|logs [api|dashboard]
Environment:
  RMF_WEB_API_PORT        localhost API port (default 18080; use 8000 if free)
  RMF_ROS_DOMAIN_ID       ROS domain shared with Office (default 142)
  RMF_RMW_IMPLEMENTATION  RMW shared with Office (default rmw_cyclonedds_cpp)
Dashboard: http://localhost:3000
HELP
}
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
image() {
  /usr/bin/python3 - "$versions" "$1" <<'PY'
import sys
import yaml
web = yaml.safe_load(open(sys.argv[1]))['rmf_web']
print(f"{web[sys.argv[2] + '_image']}@{web[sys.argv[2] + '_digest']}")
PY
}
port_available() {
  /usr/bin/python3 - "$1" <<'PY'
import socket
import sys
port = int(sys.argv[1])
with socket.socket() as sock:
    try:
        sock.bind(('0.0.0.0', port))
    except OSError as error:
        raise SystemExit(f'Port {port} is unavailable: {error}')
PY
}
container_state() {
  docker inspect --format '{{.State.Status}}' "$1" 2>/dev/null || true
}
ensure_container_absent() {
  local name=$1 state
  state=$(container_state "$name")
  [[ -z $state ]] || fail "Container $name already exists ($state); inspect it or run scripts/rmf_web.sh down"
}
pull_if_missing() {
  local ref=$1
  docker image inspect "$ref" >/dev/null 2>&1 || docker pull "$ref"
}
start_dashboard() {
  local state label dashboard_image dashboard_ready=false
  state=$(container_state "$dashboard_name")
  if [[ -n $state ]]; then
    label=$(docker inspect --format '{{ index .Config.Labels "org.open-rmf.project" }}' "$dashboard_name")
    [[ $label == OpenRMF_Jazzy_Demo ]] || fail "Refusing to replace unmanaged container $dashboard_name"
    if [[ $state == running ]]; then docker stop --time 15 "$dashboard_name" >/dev/null; fi
    docker rm "$dashboard_name" >/dev/null
  fi
  port_available 3000 || fail 'Port 3000 is unavailable for the Dashboard'
  dashboard_image=$(image dashboard)
  pull_if_missing "$dashboard_image"
  printf 'Starting RMF Web Dashboard at http://localhost:3000 (API=%s, trajectory=%s)\n' "$api_url" "$trajectory_url"
  docker run -d --name "$dashboard_name" --publish "127.0.0.1:3000:3000" \
    --label org.open-rmf.project=OpenRMF_Jazzy_Demo \
    --mount "type=bind,src=$root/scripts/rmf_web_dashboard_entrypoint.sh,dst=/tmp/rmf_web_dashboard_entrypoint.sh,readonly" \
    -e RMF_SERVER_URL="$api_url" -e TRAJECTORY_SERVER_URL="$trajectory_url" \
    --entrypoint /bin/sh "$dashboard_image" /tmp/rmf_web_dashboard_entrypoint.sh
  for _ in {1..45}; do
    if curl -fsS --max-time 2 http://127.0.0.1:3000/ -o /dev/null 2>/dev/null; then dashboard_ready=true; break; fi
    [[ $(container_state "$dashboard_name") == running ]] || break
    sleep 1
  done
  "$dashboard_ready" || { docker logs --tail 80 "$dashboard_name" >&2; fail 'Dashboard did not become ready; stop the managed Dashboard with scripts/rmf_web.sh down'; }
  /usr/bin/python3 "$root/scripts/verify_dashboard_config.py" \
    http://127.0.0.1:3000/ "$api_url" "$trajectory_url" || {
      docker logs --tail 80 "$dashboard_name" >&2
      fail 'The browser-served Dashboard bundle does not use the configured URLs'
    }
}

case $action in
  -h|--help|help) usage; exit 0 ;;
  up|dashboard-restart|down|status|logs) ;;
  *) fail "Unknown action: $action" ;;
esac

case $action in
  up)
    command -v docker >/dev/null || fail 'Docker CLI is required for RMF Web; install Docker Engine using its official Ubuntu instructions'
    command -v curl >/dev/null || fail 'Install curl to check API and Dashboard readiness'
    docker info >/dev/null 2>&1 || fail 'Docker daemon is unavailable or this user cannot access it; start Docker and check Docker group/permissions'
    [[ $api_port =~ ^[0-9]+$ && $api_port -ge 1024 && $api_port -le 65535 ]] || fail 'RMF_WEB_API_PORT must be 1024–65535'
    [[ $domain =~ ^(0|[1-9][0-9]{0,2})$ && $domain -le 232 ]] || fail 'ROS domain must be 0–232'
    [[ $rmw == rmw_cyclonedds_cpp ]] || fail 'The verified RMF Web profile requires rmw_cyclonedds_cpp; Fast DDS previously returned a building_map 404'
    api_state=$(container_state "$api_name")
    dashboard_state=$(container_state "$dashboard_name")
    if [[ $api_state == running && $dashboard_state == running ]]; then
      for expected in "RMF_WEB_API_PORT=$api_port" "ROS_DOMAIN_ID=$domain" "RMW_IMPLEMENTATION=$rmw"; do
        docker inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$api_name" | grep -Fxq "$expected" ||
          fail "The running API container differs from $expected; run scripts/rmf_web.sh down, then up with the desired settings"
      done
      if /usr/bin/python3 "$root/scripts/verify_dashboard_config.py" \
        http://127.0.0.1:3000/ "$api_url" "$trajectory_url" >/dev/null 2>&1; then
        printf 'RMF Web is already running: Dashboard http://localhost:3000, API %s\n' "$api_url"
        exit 0
      fi
      printf 'Dashboard bundle configuration is stale; replacing the Dashboard container only.\n'
      start_dashboard
      exit 0
    fi
    if [[ $api_state == running && $dashboard_state != running ]]; then
      for expected in "RMF_WEB_API_PORT=$api_port" "ROS_DOMAIN_ID=$domain" "RMW_IMPLEMENTATION=$rmw"; do
        docker inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$api_name" | grep -Fxq "$expected" ||
          fail "The running API container differs from $expected; run scripts/rmf_web.sh down, then up with the desired settings"
      done
      curl -fsS --connect-timeout 2 --max-time 4 "$api_bind_url/openapi.json" -o /dev/null || fail "RMF API is not responding at $api_bind_url"
      start_dashboard
      exit 0
    fi
    [[ -z $dashboard_state ]] || fail "Dashboard container exists without a running API; run scripts/rmf_web.sh down, then up"
    port_available "$api_port" || fail "Free localhost API port $api_port or set RMF_WEB_API_PORT to another port"
    port_available 3000 || fail 'Port 3000 is unavailable for the Dashboard'
    ensure_container_absent "$api_name"
    ensure_container_absent "$dashboard_name"
    api_image=$(image api)
    pull_if_missing "$api_image"
    printf 'Starting RMF Web API at %s (ROS_DOMAIN_ID=%s, RMW=%s)\n' "$api_bind_url" "$domain" "$rmw"
    docker run -d --name "$api_name" --network host \
      --label org.open-rmf.project=OpenRMF_Jazzy_Demo \
      --mount "type=bind,src=$root/config/rmf_web_local.py,dst=/tmp/rmf_web_local.py,readonly" \
      -e RMF_API_SERVER_CONFIG=/tmp/rmf_web_local.py \
      -e RMF_WEB_API_PORT="$api_port" -e RMF_SERVER_USE_SIM_TIME=true \
      -e ROS_DOMAIN_ID="$domain" -e RMW_IMPLEMENTATION="$rmw" \
      -e ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST "$api_image"
    ready=false
    for _ in {1..45}; do
      if curl -fsS --max-time 2 "$api_bind_url/openapi.json" -o /dev/null 2>/dev/null; then ready=true; break; fi
      [[ $(container_state "$api_name") == running ]] || break
      sleep 1
    done
    "$ready" || { docker logs --tail 80 "$api_name" >&2; fail 'API did not become ready; stop managed containers with scripts/rmf_web.sh down'; }
    start_dashboard
    printf 'API docs: %s/docs\nOpenAPI: %s/openapi.json\n' "$api_url" "$api_url"
    ;;
  dashboard-restart)
    command -v docker >/dev/null || fail 'Docker CLI is required for RMF Web'
    command -v curl >/dev/null || fail 'Install curl to check API and Dashboard readiness'
    docker info >/dev/null 2>&1 || fail 'Docker daemon is unavailable or this user cannot access it'
    [[ $api_port =~ ^[0-9]+$ && $api_port -ge 1024 && $api_port -le 65535 ]] || fail 'RMF_WEB_API_PORT must be 1024–65535'
    [[ $rmw == rmw_cyclonedds_cpp ]] || fail 'The verified RMF Web profile requires rmw_cyclonedds_cpp'
    api_state=$(container_state "$api_name")
    [[ $api_state == running ]] || fail "RMF API container $api_name is not running; use scripts/rmf_web.sh up first"
    for expected in "RMF_WEB_API_PORT=$api_port" "ROS_DOMAIN_ID=$domain" "RMW_IMPLEMENTATION=$rmw"; do
      docker inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$api_name" | grep -Fxq "$expected" ||
        fail "The running API container differs from $expected; API restart is required, which this command will not perform"
    done
    curl -fsS --connect-timeout 2 --max-time 4 "$api_bind_url/openapi.json" -o /dev/null || fail "RMF API is not responding at $api_bind_url"
    start_dashboard
    ;;
  down)
    for name in "$dashboard_name" "$api_name"; do
      state=$(container_state "$name")
      if [[ -n $state ]]; then
        label=$(docker inspect --format '{{ index .Config.Labels "org.open-rmf.project" }}' "$name")
        [[ $label == OpenRMF_Jazzy_Demo ]] || fail "Refusing to remove unmanaged container $name"
        if [[ $state == running ]]; then docker stop --time 15 "$name" >/dev/null; fi
        docker rm "$name" >/dev/null
        printf 'Removed this project container: %s\n' "$name"
      else
        printf '%s: absent\n' "$name"
      fi
    done
    ;;
  status)
    docker ps -a --filter "name=^/${api_name}$" --filter "name=^/${dashboard_name}$" \
      --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'
    for url in "$api_url/openapi.json" http://127.0.0.1:3000/; do
      if curl -fsS --connect-timeout 2 --max-time 4 "$url" -o /dev/null 2>/dev/null; then printf 'HTTP OK %s\n' "$url"; else printf 'HTTP unavailable %s\n' "$url"; fi
    done
    ;;
  logs)
    target=${2:-api}
    case $target in api) name=$api_name ;; dashboard) name=$dashboard_name ;; *) fail 'Choose logs api or logs dashboard' ;; esac
    docker logs --tail 100 --follow "$name"
    ;;
esac
