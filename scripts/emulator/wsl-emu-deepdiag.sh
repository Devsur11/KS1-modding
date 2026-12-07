#!/bin/bash
# Deep kppmods diag on a Kindle guest. Usage: wsl-emu-deepdiag.sh [host] [port] [key]
set -u
HOST="${1:-127.0.0.1}"
PORT="${2:-4042}"
KEY="${3:-$HOME/eink-emulator/build/ssh/id_ed25519}"
SSH="ssh -n -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i $KEY -p $PORT root@$HOST"
$SSH '
echo "=== kpp processes ==="; ps w 2>/dev/null | grep -i kpp | grep -v grep | cut -c1-120
echo "=== upstart ==="; /sbin/initctl status kppmods 2>&1; /sbin/initctl status kppmods-storage 2>&1
echo "=== broker health ==="; /var/run/eink-sdk/usr/bin/kppmod --request health </dev/null 2>&1 | head -5
echo "=== kppmod status ==="; . /var/local/kindle-opkg/env 2>/dev/null; kppmod status 2>&1 | head -40
echo "=== native diag ==="; ls /var/run/kppmods/native/ 2>&1; cat /var/run/kppmods/native/*.status 2>/dev/null | head -30
echo "=== messages ==="; tail -n 60 /var/log/messages 2>/dev/null | grep -a -i -e kppmod -e lipc -e hermes -e "activation\|register" | tail -15
' 2>&1 | head -80
echo DEEPDIAG-DONE
