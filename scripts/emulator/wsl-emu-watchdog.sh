#!/bin/bash
# Emulator watchdog: sleep, then print boot state. Re-arm by re-running.
# Usage: wsl-emu-watchdog.sh [seconds, default 300]
set -u
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
WAIT="${1:-300}"
sleep "$WAIT"
cd "$EMU_DIR"
date
L="machines/$EMU_MACHINE/$EMU_MACHINE.serial.log"
echo "--- serial framework/home/opkg markers ---"
tr -d '\0' < "$L" | grep -a -i -e framework -e opkg -e eink-sdk | tail -6
echo "--- guest uptime ---"
du -h "machines/$EMU_MACHINE/disk.qcow2" | cut -f1
echo "--- ssh probe ---"
timeout 20 ssh -n -o BatchMode=yes -o ConnectTimeout=5 \
  -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
  -i "$EMU_KEY" -p "$EMU_SSH_PORT" "$EMU_USER@$EMU_HOST" \
  'uptime; ls -d /mnt/us/.eink-sdk' 2>&1 | tail -4
echo WATCHDOG-DONE
