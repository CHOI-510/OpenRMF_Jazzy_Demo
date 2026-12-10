#!/usr/bin/env bash
set -eo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
"$root/scripts/check_environment.sh"
"$root/scripts/verify_assets.sh" --installed "$@"
exec "$root/scripts/validate.sh" office "$@"
