#!/bin/bash
# Check KPP app-manager jobs and mounts, then attempt a framework start.
# Usage: wsl-emu-kpp.sh [host] [port] [key]
set -u
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
HOST="${1:-$EMU_HOST}"
PORT="${2:-$EMU_SSH_PORT}"
KEY="${3:-$EMU_KEY}"
S="ssh -n -o BatchMode=yes -o ConnectTimeout=8 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i $KEY -p $PORT $EMU_USER@$HOST"
echo "=== jobs ==="
timeout 25 $S '/sbin/initctl list 2>&1 | grep -i -e kpp -e lipc -e framework -e appman -e bridge' 2>&1 | head -15
echo "=== mounts ==="
timeout 25 $S 'grep -e " /mnt/us " -e mntus -e kppmods /proc/mounts' 2>&1 | head -10
echo "=== cache ==="
timeout 25 $S 'ls /var/local/kppmods/ 2>&1; ls /var/local/kppmods/current/bin 2>&1' 2>&1 | head -8
echo KPP-CHECK-DONE
