#!/bin/bash
# Copy files to or from the Kindle using the .env connection settings.
#
# Usage:
#   kindle-scp.sh [--emulator] LOCAL REMOTE_PATH
#   kindle-scp.sh [--emulator] --download REMOTE_PATH LOCAL
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
if [ "${1:-}" = "--emulator" ]; then use_emulator; shift; fi
MODE=upload
if [ "${1:-}" = "--download" ]; then MODE=download; shift; fi
require_kindle_host
ensure_key
if [ "$#" -ne 2 ]; then
  printf 'Usage: %s [--emulator] LOCAL REMOTE_PATH\n' "$0" >&2
  printf '       %s [--emulator] --download REMOTE_PATH LOCAL\n' "$0" >&2
  exit 2
fi
# shellcheck disable=SC2046
if [ "$MODE" = download ]; then
  exec $(scp_base) -r "$KINDLE_USER@$KINDLE_HOST:$1" "$2"
else
  exec $(scp_base) -r "$1" "$KINDLE_USER@$KINDLE_HOST:$2"
fi
