#!/bin/bash
# Check KPP app-manager jobs and mounts, then attempt a framework start.
# Usage: wsl-emu-kpp.sh [host] [port] [key]
set -u
HOST="${1:-127.0.0.1}"
PORT="${2:-4022}"
KEY="${3:-$HOME/eink-emulator/build/ssh/id_ed25519}"
S="ssh -n -o BatchMode=yes -o ConnectTimeout=8 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i $KEY -p $PORT root@$HOST"
echo "=== jobs ==="
timeout 25 $S '/sbin/initctl list 2>&1 | grep -i -e kpp -e lipc -e framework -e appman -e bridge' 2>&1 | head -15
echo "=== mounts ==="
timeout 25 $S 'grep -e " /mnt/us " -e mntus -e kppmods /proc/mounts' 2>&1 | head -10
echo "=== cache ==="
timeout 25 $S 'ls /var/local/kppmods/ 2>&1; ls /var/local/kppmods/current/bin 2>&1' 2>&1 | head -8
echo KPP-CHECK-DONE
