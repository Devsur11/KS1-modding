#!/bin/bash
# Probe kppmod CLI behavior explicitly (exit codes included).
set -u
HOST="127.0.0.1"
PORT="4022"
KEY="$HOME/eink-emulator/build/ssh/id_ed25519"
S="ssh -n -o BatchMode=yes -o ConnectTimeout=8 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i $KEY -p $PORT root@$HOST"
timeout 40 $S 'export PATH=/var/run/eink-sdk/usr/bin:$PATH; which kppmod; kppmod --help 2>&1 | head -8'
echo "=== configuration ==="
timeout 40 $S 'export PATH=/var/run/eink-sdk/usr/bin:$PATH; kppmod configuration 2>&1' | head -c 600
echo ""
echo "=== status ==="
timeout 40 $S 'export PATH=/var/run/eink-sdk/usr/bin:$PATH; kppmod status 2>&1; echo STATUS-RC=$?' | head -20
echo CLI-PROBE-DONE
