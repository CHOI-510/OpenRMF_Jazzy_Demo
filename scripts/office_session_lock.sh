#!/usr/bin/env bash

acquire_office_session_lock() {
  local output=$1 domain=$2
  mkdir -p -- "$output/locks"
  exec 9>"$output/locks/office-domain-$domain.lock"
  if ! flock -n 9; then
    printf 'ERROR: An Office launch already holds domain %s for this project. Stop it with Ctrl+C in its launch terminal; inspect: %s/ros-logs\n' \
      "$domain" "$output" >&2
    return 1
  fi
}
