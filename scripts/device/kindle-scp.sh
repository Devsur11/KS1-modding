#!/bin/bash
# Copy a local file to the Kindle using the .env connection settings.
#
# Usage: kindle-scp.sh [--emulator] LOCAL REMOTE_PATH
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
if [ "${1:-}" = "--emulator" ]; then use_emulator; shift; fi
require_kindle_host
ensure_key
if [ "$#" -ne 2 ]; then
  printf 'Usage: %s LOCAL REMOTE_PATH\n' "$0" >&2
  exit 2
fi
# shellcheck disable=SC2046
exec $(scp_base) "$1" "$KINDLE_USER@$KINDLE_HOST:$2"
