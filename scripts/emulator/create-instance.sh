#!/bin/bash
# Create the persistent emulator machine from .env settings.
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
cd "$EMU_DIR"
args=(create "$EMU_MACHINE" --model "$EMU_MODEL" --profile "$EMU_PROFILE")
if [ -n "${EMU_FIRMWARE:-}" ]; then
  args+=(--firmware "$EMU_FIRMWARE")
fi
exec ./eink "${args[@]}"
