#!/bin/sh
set -eu

# The pinned demo-dashboard image's upstream entrypoint substitutes these
# variables into index.html, but this image's compiled JS still contains the
# localhost:8000/8006 defaults. Patch those defaults before starting upstream.
dashboard_dir=${DASHBOARD_DIR:-/opt/dashboard}
index_template=${INDEX_TEMPLATE:-/opt/index.html.template}
api_url=${RMF_SERVER_URL:-http://localhost:8000}
trajectory_url=${TRAJECTORY_SERVER_URL:-ws://localhost:8006}

fail() { printf 'Dashboard config error: %s\n' "$*" >&2; exit 1; }
escape_sed_replacement() { printf '%s' "$1" | sed 's/[\\&|]/\\&/g'; }

[ -d "$dashboard_dir/assets" ] || fail "Missing assets directory: $dashboard_dir/assets"
[ -f "$index_template" ] || fail "Missing upstream index template: $index_template"
api_replacement=$(escape_sed_replacement "$api_url")
trajectory_replacement=$(escape_sed_replacement "$trajectory_url")
api_default='http://localhost:8000'
trajectory_default='http://localhost:8006'
api_found=false
trajectory_found=false

for bundle in "$dashboard_dir"/assets/*.js; do
  [ -f "$bundle" ] || continue
  if grep -Fq "$api_default" "$bundle"; then
    sed -i "s|$api_default|$api_replacement|g" "$bundle"
    api_found=true
  elif grep -Fq "$api_url" "$bundle"; then
    api_found=true
  fi
  if grep -Fq "$trajectory_default" "$bundle"; then
    sed -i "s|$trajectory_default|$trajectory_replacement|g" "$bundle"
    trajectory_found=true
  elif grep -Fq "$trajectory_url" "$bundle"; then
    trajectory_found=true
  fi
done

[ "$api_found" = true ] || fail "API URL is neither a known upstream default nor configured in a JS bundle: $api_url"
[ "$trajectory_found" = true ] || fail "Trajectory URL is neither a known upstream default nor configured in a JS bundle: $trajectory_url"

# A new URL makes the browser fetch the changed JS even if it cached the old
# same-named upstream bundle. Keep the query stable for a given URL pair.
cache_key=$(printf '%s\n%s\n' "$api_url" "$trajectory_url" | cksum | cut -d ' ' -f 1)
template_tmp="$index_template.rmf-config-tmp"
sed -e 's/?rmf_config=[0-9]*//' \
  -e "s|\\(src=\"[^\"]*\\.js\)\"|\\1?rmf_config=$cache_key\"|g" \
  "$index_template" > "$template_tmp"
grep -Fq "?rmf_config=$cache_key" "$template_tmp" || {
  rm -f "$template_tmp"
  fail 'Could not add a cache key to the Dashboard JavaScript URL'
}
mv "$template_tmp" "$index_template"

if [ "${RMF_DASHBOARD_CONFIG_ONLY:-0}" = 1 ]; then
  printf 'Configured dashboard API URL: %s\n' "$api_url"
  printf 'Configured dashboard trajectory URL: %s\n' "$trajectory_url"
  exit 0
fi

printf 'Configured dashboard API URL: %s\n' "$api_url"
printf 'Configured dashboard trajectory URL: %s\n' "$trajectory_url"
exec /usr/local/bin/docker-entrypoint.sh "$@"
