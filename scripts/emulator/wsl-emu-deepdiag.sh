#!/bin/bash
# Deep kppmods diag on the emulator guest.
# Usage: wsl-emu-deepdiag.sh [host] [port] [key]
set -u
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
HOST="${1:-$EMU_HOST}"
PORT="${2:-$EMU_SSH_PORT}"
KEY="${3:-$EMU_KEY}"
SSH="ssh -n -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i $KEY -p $PORT $EMU_USER@$HOST"
$SSH '
echo "=== kpp processes ==="; ps w 2>/dev/null | grep -i kpp | grep -v grep | cut -c1-120
echo "=== upstart ==="; /sbin/initctl status kppmods 2>&1; /sbin/initctl status kppmods-storage 2>&1
echo "=== broker health ==="; /var/run/eink-sdk/usr/bin/kppmod --request health </dev/null 2>&1 | head -5
echo "=== kppmod status ==="; . /var/local/kindle-opkg/env 2>/dev/null; kppmod status 2>&1 | head -40
echo "=== native diag ==="; ls /var/run/kppmods/native/ 2>&1; cat /var/run/kppmods/native/*.status 2>/dev/null | head -30
echo "=== messages ==="; tail -n 60 /var/log/messages 2>/dev/null | grep -a -i -e kppmod -e lipc -e hermes -e "activation\|register" | tail -15
' 2>&1 | head -80
echo DEEPDIAG-DONE
