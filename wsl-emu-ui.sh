#!/bin/bash
# Ask the guest what the UI is showing via LIPC.
set -u
HOST="127.0.0.1"
PORT="4022"
KEY="$HOME/eink-emulator/build/ssh/id_ed25519"
S="ssh -n -o BatchMode=yes -o ConnectTimeout=8 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i $KEY -p $PORT root@$HOST"
timeout 30 $S 'for p in currentApp topApp activeApp; do printf "%s=" "$p"; /usr/bin/lipc-get-prop com.lab126.appmgrd "$p" 2>&1 | head -1; done; /usr/bin/lipc-probe 2>/dev/null | grep -i -m5 kpp; echo ---; tail -n 40 /var/log/messages 2>/dev/null | grep -a -i -m8 -e "framework.*start\|home\|kpp.*regist\|ui:error" | cut -c1-160'
echo UI-QUERY-DONE
