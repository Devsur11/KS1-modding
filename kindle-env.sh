#!/bin/bash
# Shared Kindle SSH/build environment. Source from other scripts:
#   . "$(dirname "$0")/kindle-env.sh"
# Override via env: KINDLE_HOST, KINDLE_PORT, KINDLE_USER, KINDLE_KEY, KINDLE_HOSTKEYS
set -u
KINDLE_HOST="${KINDLE_HOST:-<kindle-ip>}"
KINDLE_PORT="${KINDLE_PORT:-2222}"
KINDLE_USER="${KINDLE_USER:-root}"
KINDLE_KEY="${KINDLE_KEY:-$HOME/.ssh/id_ed25519_kindle}"
KINDLE_HOSTKEYS="${KINDLE_HOSTKEYS:-}"
# Windows-side copy of the key (accessible from WSL); staged into ~/.ssh
# on first use so OpenSSH gets strict 600 permissions.
WIN_SSH_KEY="/mnt/c/Users/<you>/.ssh/id_ed25519_kindle"

ensure_key() {
  if [ ! -f "${KINDLE_KEY:-}" ] && [ -f "$WIN_SSH_KEY" ]; then
    KINDLE_KEY="$WIN_SSH_KEY"
  fi
  case "${KINDLE_KEY:-}" in
    /mnt/c/*)
      dest="$HOME/.ssh/$(basename "$KINDLE_KEY")"
      mkdir -p "$HOME/.ssh"; chmod 700 "$HOME/.ssh"
      if [ ! -f "$dest" ] || ! cmp -s "$KINDLE_KEY" "$dest" 2>/dev/null; then
        cp "$KINDLE_KEY" "$dest"; chmod 600 "$dest"
      fi
      KINDLE_KEY="$dest"
      export KINDLE_KEY
      ;;
  esac
}
WIN_ROOT="/mnt/c/Users/<you>/Desktop/kindle-modding"
LINUX_SRC="$HOME/kppmods"
DIST_HF="$HOME/kppmods/dist/kindlehf"
DIST_PW2="$HOME/kppmods/dist/kindlepw2"
BACKUP_DIR="$WIN_ROOT/backups"
TOOL_HF="$HOME/kindle-toolchain/arm-kindlehf-linux-gnueabihf"
TOOL_PW2="$HOME/kindle-toolchain/arm-kindlepw2-linux-gnueabi"
# Exact koxtoolchain outputs (preferred when present)
XTOOLS_HF="$HOME/x-tools/arm-kindlehf-linux-gnueabihf"
XTOOLS_PW2="$HOME/x-tools/arm-kindlepw2-linux-gnueabi"

ssh_base() {
  # prints ssh base command; use as: $(ssh_base) <remote command>
  local args="ssh -o BatchMode=yes -o ConnectTimeout=10 -p $KINDLE_PORT"
  if [ -n "$KINDLE_KEY" ]; then args="$args -i $KINDLE_KEY"; fi
  if [ -n "$KINDLE_HOSTKEYS" ]; then
    args="$args -o UserKnownHostsFile=$KINDLE_HOSTKEYS -o StrictHostKeyChecking=accept-new"
  else
    args="$args -o StrictHostKeyChecking=accept-new"
  fi
  printf '%s' "$args $KINDLE_USER@$KINDLE_HOST"
}

scp_base() {
  local args="scp -O -o BatchMode=yes -o ConnectTimeout=10 -P $KINDLE_PORT"
  if [ -n "$KINDLE_KEY" ]; then args="$args -i $KINDLE_KEY"; fi
  if [ -n "$KINDLE_HOSTKEYS" ]; then
    args="$args -o UserKnownHostsFile=$KINDLE_HOSTKEYS -o StrictHostKeyChecking=accept-new"
  else
    args="$args -o StrictHostKeyChecking=accept-new"
  fi
  printf '%s' "$args"
}

toolchain_for() {
  # $1 = kindlehf|kindlepw2 -> prints KPPMODS_TOOLCHAIN_ROOT
  if [ "${1:-kindlehf}" = "kindlepw2" ]; then
    if [ -x "$XTOOLS_PW2/bin/arm-kindlepw2-linux-gnueabi-g++" ]; then printf '%s' "$XTOOLS_PW2";
    else printf '%s' "$TOOL_PW2"; fi
  else
    if [ -x "$XTOOLS_HF/bin/arm-kindlehf-linux-gnueabihf-g++" ]; then printf '%s' "$XTOOLS_HF";
    else printf '%s' "$TOOL_HF"; fi
  fi
}
