#!/bin/bash
# Check emulator display + guest framework state. No guest writes.
# Usage: wsl-emu-check.sh [machine] [ssh-port]
set -u
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
MACHINE="${1:-$EMU_MACHINE}"
PORT="${2:-$EMU_SSH_PORT}"
cd "$EMU_DIR"
echo "=== display state ==="
python3 scripts/eink-qmp.py --machine "$MACHINE" display 2>&1 | head -15
echo "=== guest processes ==="
timeout 30 ssh -n -o BatchMode=yes -o ConnectTimeout=5 \
  -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
  -i "$EMU_KEY" -p "$PORT" "$EMU_USER@$EMU_HOST" \
  'cat /etc/prettyversion.txt; ps w | grep -i -m5 kpp | cut -c1-100; /sbin/initctl list 2>/dev/null | grep -i -m8 -e kpp -e framework -e lipc' 2>&1 | head -20
echo EMU-CHECK-DONE
