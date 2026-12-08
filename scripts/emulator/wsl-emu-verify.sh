#!/bin/bash
# Verify kppmods activation on the emulator and capture the screen.
# Usage: wsl-emu-verify.sh [machine] [ssh-port]
set -u
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
MACHINE="${1:-$EMU_MACHINE}"
PORT="${2:-$EMU_SSH_PORT}"
cd "$EMU_DIR"
export PATH="$HOME/bin:$PATH"
echo "=== pending jobs ==="
timeout 30 ssh -n -o BatchMode=yes -o ConnectTimeout=5 \
  -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
  -i "$EMU_KEY" -p "$PORT" "$EMU_USER@$EMU_HOST" \
  '. /var/local/kindle-opkg/env 2>/dev/null; kppmod status' 2>/dev/null \
  | python3 -c "import sys,json; print('pending:', json.load(sys.stdin).get('pending_jobs'))"
python3 scripts/eink-qmp.py --machine "$MACHINE" screendump /tmp/emu-kppmods.ppm
python3 "$HERE/../tools/convert-shot.py" /tmp/emu-kppmods.ppm /tmp/emu-kppmods.png
echo "VERIFY-DONE: /tmp/emu-kppmods.png"
