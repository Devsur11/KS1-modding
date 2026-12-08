#!/bin/bash
# Run a command on the Kindle using the .env connection settings.
# With no arguments, opens an interactive shell.
#
# Usage: kindle-ssh.sh [command ...]
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
if [ "${1:-}" = "--emulator" ]; then use_emulator; shift; fi
require_kindle_host
ensure_key
# shellcheck disable=SC2046
exec $(ssh_base) "$@"
