#!/bin/bash
# Ask the guest what the UI is showing via LIPC.
set -u
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
S="ssh -n -o BatchMode=yes -o ConnectTimeout=8 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i $EMU_KEY -p $EMU_SSH_PORT $EMU_USER@$EMU_HOST"
timeout 30 $S 'for p in currentApp topApp activeApp; do printf "%s=" "$p"; /usr/bin/lipc-get-prop com.lab126.appmgrd "$p" 2>&1 | head -1; done; /usr/bin/lipc-probe 2>/dev/null | grep -i -m5 kpp; echo ---; tail -n 40 /var/log/messages 2>/dev/null | grep -a -i -m8 -e "framework.*start\|home\|kpp.*regist\|ui:error" | cut -c1-160'
echo UI-QUERY-DONE
