#!/bin/bash
# Deploy freshly cross-compiled kppmods to Kindle over SSH.
# Flow: auto-backup PC copy -> upload dist -> server-side backup ->
# copy into /mnt/us/.eink-sdk/usr -> prepare-runtime -> kppmods-start -> verify.
# Usage: kindle-deploy.sh [--host H] [--port P] [--user U] [--key PATH] [--emulator]
#        [--target kindlehf|kindlepw2] [--dist DIR] [--skip-backup] [--no-restart]
# --no-restart installs files/links but defers runtime activation and reload.
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
TARGET="kindlehf"
DIST=""
SKIP_BACKUP=0
RESTART=1
# Fresh-install deny-list. The runtime always enables ui-host and mod-manager.
# Enabled by default: scribe-toolkit, kindle-package-manager, system-tools,
# browser-downloads. Everything else starts disabled.
DEFAULT_DISABLED_JSON='["launcher","custom-icons","quick-settings","quick-tools","status-items","org.kppmods.statusbar","antidox","hide-help","hide-legal","fake-registration"]'
while [ $# -gt 0 ]; do
  case "$1" in
    --host) KINDLE_HOST="$2"; shift 2;;
    --host=*) KINDLE_HOST="${1#--host=}"; shift;;
    --port) KINDLE_PORT="$2"; shift 2;;
    --port=*) KINDLE_PORT="${1#--port=}"; shift;;
    --user) KINDLE_USER="$2"; shift 2;;
    --user=*) KINDLE_USER="${1#--user=}"; shift;;
    --key) KINDLE_KEY="$2"; shift 2;;
    --key=*) KINDLE_KEY="${1#--key=}"; shift;;
    --target) TARGET="$2"; shift 2;;
    --target=*) TARGET="${1#--target=}"; shift;;
    --dist) DIST="$2"; shift 2;;
    --dist=*) DIST="${1#--dist=}"; shift;;
    --skip-backup) SKIP_BACKUP=1; shift;;
    --no-restart) RESTART=0; shift;;
    --emulator) use_emulator; shift;;
    -h|--help) sed -n '2,8p' "$0"; exit 0;;
    *) echo "unknown arg: $1" >&2; exit 2;;
  esac
done
if [ -z "$DIST" ]; then
  if [ "$TARGET" = "kindlepw2" ]; then DIST="$DIST_PW2"; else DIST="$DIST_HF"; fi
fi
if [ ! -f "$DIST/usr/bin/kppmod" ]; then
  echo "dist payload missing: $DIST/usr/bin/kppmod" >&2
  echo "run build-kindlehf.sh --target $TARGET first" >&2
  exit 1
fi
ensure_key
require_kindle_host
SSH="$(ssh_base)"
SCP="$(scp_base)"
TS="$(date +%Y%m%d-%H%M%S)"
echo "target: $TARGET  dist: $DIST"
echo "kindle: $KINDLE_USER@$KINDLE_HOST:$KINDLE_PORT"
echo "key: ${KINDLE_KEY:-<none>}"
$SSH "echo ok && ls -d /mnt/us/.eink-sdk >/dev/null && echo sdk-present"
if [ "$SKIP_BACKUP" = 0 ]; then
  echo "=== pre-deploy backup to PC ==="
  "$HERE/kindle-backup.sh" --host "$KINDLE_HOST" --port "$KINDLE_PORT" --user "$KINDLE_USER" ${KINDLE_KEY:+--key "$KINDLE_KEY"} --out "$BACKUP_DIR"
fi
echo "=== upload payload ==="
$SSH "rm -rf /tmp/kppmods-new && mkdir -p /tmp/kppmods-new"
tar czf - -C "$DIST" usr | $SSH "tar xzf - -C /tmp/kppmods-new && ls -R /tmp/kppmods-new/usr | head -30"
echo "=== install into /mnt/us/.eink-sdk ==="
$SSH "set -eu
TS=$TS
BK=/mnt/us/.eink-sdk-backup-\$TS
mkdir -p \$BK
for p in usr/bin/kppmod usr/bin/kppmods-start usr/lib/kppmods usr/share/kppmods manifests/kppmods.links; do
  if [ -e /mnt/us/.eink-sdk/\$p ]; then cp -a /mnt/us/.eink-sdk/\$p \$BK/\$(echo \$p | tr / _).bak; fi
done
if [ -f /mnt/us/.eink-sdk/manifests/kppmods.links ]; then
  /mnt/us/.eink-sdk/usr/libexec/eink-sdk-links remove /var/run/eink-sdk /mnt/us/.eink-sdk/manifests/kppmods.links || true
fi
cp -af /tmp/kppmods-new/usr/bin/kppmod /tmp/kppmods-new/usr/bin/kppmods-start /mnt/us/.eink-sdk/usr/bin/
rm -rf /mnt/us/.eink-sdk/usr/lib/kppmods /mnt/us/.eink-sdk/usr/share/kppmods
cp -a /tmp/kppmods-new/usr/lib/kppmods /mnt/us/.eink-sdk/usr/lib/kppmods
cp -a /tmp/kppmods-new/usr/share/kppmods /mnt/us/.eink-sdk/usr/share/kppmods
mkdir -p /mnt/us/.eink-sdk/var/lib/kppmods
if [ ! -f /mnt/us/.eink-sdk/var/lib/kppmods/disabled.json ]; then
  printf '%s\n' '$DEFAULT_DISABLED_JSON' > /mnt/us/.eink-sdk/var/lib/kppmods/disabled.json
  echo 'initial disabled set: $DEFAULT_DISABLED_JSON'
else
  echo 'keeping existing disabled set'
fi
sync
echo installed; ls -l /mnt/us/.eink-sdk/usr/bin/kppmod
echo device-backup: \$BK"
echo "=== runtime links manifest (direct-copy has no opkg manifest) ==="
$SSH "set -eu
M=/mnt/us/.eink-sdk/manifests/kppmods.links
{
  printf 'directory\t-\t/var/run/eink-sdk/usr\n'
  printf 'directory\t-\t/var/run/eink-sdk/usr/bin\n'
  printf 'directory\t-\t/var/run/eink-sdk/usr/lib\n'
  printf 'directory\t-\t/var/run/eink-sdk/usr/share\n'
  cd /mnt/us/.eink-sdk/usr
  find bin lib/kppmods share/kppmods share/licenses/kppmods -type d 2>/dev/null | while IFS= read -r d; do
    printf 'directory\t-\t/var/run/eink-sdk/usr/%s\n' \"\$d\"
  done
  find bin/kppmod bin/kppmods-start lib/kppmods share/kppmods share/licenses/kppmods -type f 2>/dev/null | while IFS= read -r f; do
    printf 'file\t/mnt/us/.eink-sdk/usr/%s\t/var/run/eink-sdk/usr/%s\n' \"\$f\" \"\$f\"
  done
  find bin/kppmod bin/kppmods-start lib/kppmods share/kppmods -type l 2>/dev/null | while IFS= read -r l; do
    printf 'symlink\t%s\t/var/run/eink-sdk/usr/%s\n' \"\$(readlink \"\$l\")\" \"\$l\"
  done
} > \$M.new
mv \$M.new \$M
/mnt/us/.eink-sdk/usr/libexec/eink-sdk-links apply /var/run/eink-sdk \$M
ls -l /var/run/eink-sdk/usr/bin/kppmod /var/run/eink-sdk/usr/bin/kppmods-start"
echo "=== scriptlet (opkg postinst equivalent) ==="
$SSH "mkdir -p /mnt/us/documents && cp -f /mnt/us/.eink-sdk/usr/share/kppmods/kppmods.sh /mnt/us/documents/kppmods.sh && ls -l /mnt/us/documents/kppmods.sh"
echo "=== rebuild runtime cache + restart ==="
if [ "$RESTART" = 1 ]; then
  $SSH "sh /mnt/us/.eink-sdk/control/activate && /var/run/eink-sdk/usr/bin/kppmods-start"
else
  echo "Runtime activation/restart deferred (--no-restart)."
fi
echo "=== verify ==="
$SSH "if [ -x /var/run/eink-sdk/usr/bin/kppmod ]; then /var/run/eink-sdk/usr/bin/kppmod status 2>&1 | head -30; fi"
$SSH "rm -rf /tmp/kppmods-new"
echo "OK deployed $TARGET ($TS)"
