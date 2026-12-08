#!/bin/bash
# Import a vendor firmware image for the emulator.
# Set EMU_UPDATE_BIN (and optionally EMU_MODEL) in .env first.
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
if [ -z "${EMU_UPDATE_BIN:-}" ]; then
  printf 'EMU_UPDATE_BIN is not set. Add the image path to .env.\n' >&2
  exit 2
fi
if [ ! -f "$EMU_UPDATE_BIN" ]; then
  printf 'Firmware image not found: %s\n' "$EMU_UPDATE_BIN" >&2
  exit 2
fi
cd "$EMU_DIR"
exec ./eink import "$EMU_UPDATE_BIN" --model "$EMU_MODEL"
