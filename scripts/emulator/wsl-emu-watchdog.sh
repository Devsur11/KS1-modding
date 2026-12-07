#!/bin/bash
# Emulator watchdog: sleep, then print boot state. Re-arm by re-running.
# Usage: wsl-emu-watchdog.sh [seconds, default 300]
set -u
WAIT="${1:-300}"
sleep "$WAIT"
cd "$HOME/eink-emulator"
date
L="machines/scribe1-5203dl/scribe1-5203dl.serial.log"
echo "--- serial framework/home/opkg markers ---"
tr -d '\0' < "$L" | grep -a -i -e framework -e opkg -e eink-sdk | tail -6
echo "--- guest uptime ---"
du -h machines/scribe1-5203dl/disk.qcow2 | cut -f1
echo "--- ssh probe ---"
timeout 20 ssh -n -o BatchMode=yes -o ConnectTimeout=5 \
  -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
  -i build/ssh/id_ed25519 -p 4042 root@127.0.0.1 \
  'uptime; ls -d /mnt/us/.eink-sdk' 2>&1 | tail -4
echo WATCHDOG-DONE
