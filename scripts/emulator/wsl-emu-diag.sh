#!/bin/bash
# Diagnose kppmods state on a Kindle (device or emulator).
# Usage: wsl-emu-diag.sh [host] [port] [key]
set -u
HOST="${1:-127.0.0.1}"
PORT="${2:-4042}"
KEY="${3:-$HOME/eink-emulator/build/ssh/id_ed25519}"
SSH="ssh -n -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i $KEY -p $PORT root@$HOST"
$SSH ". /var/local/kindle-opkg/env 2>/dev/null; kppmod status 2>&1" | head -30
echo "=== list ==="
$SSH ". /var/local/kindle-opkg/env 2>/dev/null; kppmod list 2>&1" | head -25
echo "=== start (full output) ==="
$SSH "sh /mnt/us/.eink-sdk/control/activate && /var/run/eink-sdk/usr/bin/kppmods-start 2>&1" | head -20
echo DIAG-DONE
