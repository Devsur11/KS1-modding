#!/bin/bash
# Start the emulator using the .env configuration.
#   run.sh                 headless; blocks until QEMU quits
#   run.sh -- -snapshot    throwaway run (discard disk changes)
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
cd "$EMU_DIR"
exec ./eink run "$EMU_MACHINE" \
  --ssh-port "$EMU_SSH_PORT" \
  --wifi-ssh-port "$EMU_WIFI_SSH_PORT" "$@"
