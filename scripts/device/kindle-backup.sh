#!/bin/bash
# Backup existing Kindle kppmods/SDK files to this PC over SSH.
# Usage: kindle-backup.sh [--host H] [--port P] [--user U] [--key PATH] [--out DIR] [--emulator]
# Output: backups/kindle-backup-<timestamp>.tgz + status files (on Windows folder).
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
OUT="$BACKUP_DIR"
while [ $# -gt 0 ]; do
  case "$1" in
    --host) KINDLE_HOST="$2"; shift 2;;
    --host=*) KINDLE_HOST="${1#--host=}"; shift;;
    --port) KINDLE_PORT="$2"; shift 2;;
    --port=*) KINDLE_PORT="${1#--port=}"; shift;;
    --user) KINDLE_USER="$2"; shift 2;;
    --key) KINDLE_KEY="$2"; shift 2;;
    --key=*) KINDLE_KEY="${1#--key=}"; shift;;
    --out) OUT="$2"; shift 2;;
    --emulator) use_emulator; shift;;
    -h|--help) sed -n '2,5p' "$0"; exit 0;;
    *) echo "unknown arg: $1" >&2; exit 2;;
  esac
done
ensure_key
require_kindle_host
SSH="$(ssh_base)"
SCP="$(scp_base)"
TS="$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"
echo "kindle: $KINDLE_USER@$KINDLE_HOST:$KINDLE_PORT"
echo "key: ${KINDLE_KEY:-<none>}"
echo "testing SSH..."
$SSH "echo ok && uname -a"
echo "collecting device state..."
$SSH "(. /var/local/kindle-opkg/env 2>/dev/null; kppmod status 2>&1 || /var/run/eink-sdk/usr/bin/kppmod status 2>&1 || true)" > "$OUT/kindle-status-$TS.txt" || true
$SSH "(. /var/local/kindle-opkg/env 2>/dev/null; kppmod list 2>&1 || /var/run/eink-sdk/usr/bin/kppmod list 2>&1 || true)" > "$OUT/kindle-list-$TS.txt" || true
$SSH "opkg list-installed 2>/dev/null | grep -i kppmods || /var/local/kindle-opkg/bin/opkg list-installed 2>/dev/null | grep -i kppmods || true" > "$OUT/kindle-opkg-$TS.txt" || true
REMOTE_TGZ="/tmp/kppmods-backup-$TS.tgz"
# NOTE: Kindle tar is BusyBox (no GNU --ignore-failed-read), so only
# archive paths that actually exist (fresh SDK has no kppmods files yet).
$SSH "files=''; for p in \
  /mnt/us/.eink-sdk/usr/bin/kppmod /mnt/us/.eink-sdk/usr/bin/kppmods-start \
  /mnt/us/.eink-sdk/usr/lib/kppmods /mnt/us/.eink-sdk/usr/share/kppmods \
  /mnt/us/.eink-sdk/manifests \
  /mnt/us/.eink-sdk/var/lib/kppmods /mnt/us/.eink-sdk/control; do \
  [ -e \"\$p\" ] && files=\"\$files \$p\"; done; \
  tar czf $REMOTE_TGZ \$files 2>/tmp/kppmods-backup-$TS.log; echo tar-exit=\$?; ls -l $REMOTE_TGZ" || true
$SCP "$KINDLE_USER@$KINDLE_HOST:$REMOTE_TGZ" "$OUT/kindle-backup-$TS.tgz"
$SCP "$KINDLE_USER@$KINDLE_HOST:/tmp/kppmods-backup-$TS.log" "$OUT/kindle-backup-$TS.log" || true
$SSH "rm -f $REMOTE_TGZ /tmp/kppmods-backup-$TS.log"
ls -l "$OUT/kindle-backup-$TS.tgz"
echo "OK: $OUT/kindle-backup-$TS.tgz"
