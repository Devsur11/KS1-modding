#!/bin/bash
# Diagnose kppmods state on the emulator.
# Usage: wsl-emu-diag.sh [host] [port] [key]
set -u
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
HOST="${1:-$EMU_HOST}"
PORT="${2:-$EMU_SSH_PORT}"
KEY="${3:-$EMU_KEY}"
SSH="ssh -n -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i $KEY -p $PORT $EMU_USER@$HOST"
$SSH ". /var/local/kindle-opkg/env 2>/dev/null; kppmod status 2>&1" | head -30
echo "=== list ==="
$SSH ". /var/local/kindle-opkg/env 2>/dev/null; kppmod list 2>&1" | head -25
echo "=== start (full output) ==="
$SSH "sh /mnt/us/.eink-sdk/control/activate && /var/run/eink-sdk/usr/bin/kppmods-start 2>&1" | head -20
echo DIAG-DONE
