#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

grep -q '<MaxAutoParticipantIndex>64</MaxAutoParticipantIndex>' config/cyclonedds-office.xml
grep -Fq 'domain=${RMF_ROS_DOMAIN_ID:-142}' scripts/rmf_demo
grep -Fq 'domain=${RMF_ROS_DOMAIN_ID:-142}' scripts/rmf_web.sh
grep -Fq 'export RMF_ROS_DOMAIN_ID=142' config/environment.env.example
grep -Fq 'export RMF_GZ_PARTITION=rmf-office-poc-142' config/environment.env.example
grep -Fq 'export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp' config/environment.env.example
grep -Fq 'RMW_IMPLEMENTATION=${RMW_IMPLEMENTATION:-rmw_cyclonedds_cpp}' scripts/rmf_demo
grep -q 'runtime-\$domain/sessions/\$session' scripts/rmf_demo
grep -q 'office-domain-\$domain.lock' scripts/office_session_lock.sh
grep -Fq 'acquire_office_session_lock "$output" "$domain"' scripts/rmf_demo
grep -Fq 'for port in "$fleet_manager_port" "$trajectory_port"' scripts/rmf_demo
grep -q 'trajectory_port:=' scripts/rmf_demo
grep -q 'fleet_config_file:=' scripts/rmf_demo
grep -q 'runtime-\$domain/sessions/\$session' scripts/rmf_demo
grep -q 'Publisher count: \[1-9\]' scripts/rmf_demo
grep -q "Unknown topic '/clock'" scripts/rmf_demo

temporary=$(mktemp -d)
trap 'rm -rf -- "$temporary"' EXIT
lock="$temporary/.openrmf-demo/locks/office-domain-142.lock"
mkdir -p -- "$(dirname -- "$lock")"

printf 'fleet_manager:\n  port: 22011\n' > "$temporary/upstream.yaml"
python3 scripts/configure_office_fleet.py "$temporary/upstream.yaml" \
  "$temporary/session.yaml" 22122
grep -q '^  port: 22122$' "$temporary/session.yaml"
grep -q '^  port: 22011$' "$temporary/upstream.yaml"

# Exercise the same production lock helper without depending on ROS, a built
# overlay, Fuel assets, GUI access, or the host's live ROS graph.
source scripts/office_session_lock.sh
acquire_office_session_lock "$temporary/.openrmf-demo" 142
if output=$(bash -c 'source "$1"; acquire_office_session_lock "$2" 142' _ \
    "$PWD/scripts/office_session_lock.sh" "$temporary/.openrmf-demo" 2>&1); then
  printf 'A duplicate Office launch unexpectedly acquired the project lock\n%s\n' "$output" >&2
  exit 1
fi
grep -q 'An Office launch already holds domain 142' <<< "$output"
printf 'PASS: bounded Cyclone profile, session config copy and duplicate-launch lock\n'
