#!/bin/bash
# Shared Kindle configuration and helpers.
#
# Every shell entry point in scripts/ sources this file. Values come from the
# repository .env (copy .env.example) and can be overridden per run by the
# command-line flags of the caller. Paths are derived from this file's own
# location, so the repository can live anywhere.
#
#   . "$(dirname "$0")/../lib/kindle-env.sh"
set -u

# scripts/lib -> repository root (Windows-visible path, normally /mnt/c/...).
_KINDLE_ENV_DIR="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
WIN_ROOT="${WIN_ROOT:-$(CDPATH= cd -- "$_KINDLE_ENV_DIR/../.." && pwd)}"

# Local configuration. .env is intentionally not committed.
ENV_FILE="${KINDLE_ENV_FILE:-$WIN_ROOT/.env}"
if [ -f "$ENV_FILE" ]; then
  # Strip CRLF so a .env created on Windows still works under WSL.
  _env_tmp="$(mktemp)"
  tr -d '\r' < "$ENV_FILE" > "$_env_tmp"
  set -a
  # shellcheck disable=SC1090
  . "$_env_tmp"
  set +a
  rm -f "$_env_tmp"
fi

expand_tilde() {
  case "${1:-}" in
    "~") printf '%s' "$HOME" ;;
    "~/"*) printf '%s/%s' "$HOME" "${1#~/}" ;;
    *) printf '%s' "${1:-}" ;;
  esac
}

# Device connection. KINDLE_HOST has no default: set it in .env.
KINDLE_HOST="${KINDLE_HOST:-}"
KINDLE_PORT="${KINDLE_PORT:-22}"
KINDLE_USER="${KINDLE_USER:-root}"
KINDLE_KEY="$(expand_tilde "${KINDLE_KEY:-}")"
WIN_SSH_KEY="$(expand_tilde "${WIN_SSH_KEY:-}")"
KINDLE_HOSTKEYS="$(expand_tilde "${KINDLE_HOSTKEYS:-}")"

# Repository paths.
SUB_KPPMODS="$WIN_ROOT/kppmods"                 # submodule: canonical source
LINUX_SRC="$(expand_tilde "${LINUX_SRC:-$HOME/kppmods}")"  # WSL build mirror
DIST_HF="$(expand_tilde "${DIST_HF:-$LINUX_SRC/dist/kindlehf}")"
DIST_PW2="$(expand_tilde "${DIST_PW2:-$LINUX_SRC/dist/kindlepw2}")"
BACKUP_DIR="$(expand_tilde "${BACKUP_DIR:-$WIN_ROOT/backups}")"
KPPMODS_URL="${KPPMODS_URL:-https://github.com/Devsur11/kppmods}"

# Toolchains (Bootlin is wired to these names by wsl-wire-bootlin.sh).
TOOL_HF="$(expand_tilde "${TOOL_HF:-$HOME/kindle-toolchain/arm-kindlehf-linux-gnueabihf}")"
TOOL_PW2="$(expand_tilde "${TOOL_PW2:-$HOME/kindle-toolchain/arm-kindlepw2-linux-gnueabi}")"
# Exact koxtoolchain outputs (preferred when present).
XTOOLS_HF="$(expand_tilde "${XTOOLS_HF:-$HOME/x-tools/arm-kindlehf-linux-gnueabihf}")"
XTOOLS_PW2="$(expand_tilde "${XTOOLS_PW2:-$HOME/x-tools/arm-kindlepw2-linux-gnueabi}")"

# Emulator (optional).
EMU_DIR="$(expand_tilde "${EMU_DIR:-$HOME/eink-emulator}")"
EMU_MACHINE="${EMU_MACHINE:-scribe1-demo}"
EMU_MODEL="${EMU_MODEL:-kindle-scribe-1}"
EMU_PROFILE="${EMU_PROFILE:-dvt}"
EMU_FIRMWARE="${EMU_FIRMWARE:-5.20.3}"
EMU_USER="${EMU_USER:-root}"
EMU_HOST="${EMU_HOST:-127.0.0.1}"
EMU_SSH_PORT="${EMU_SSH_PORT:-4042}"
EMU_WIFI_SSH_PORT="${EMU_WIFI_SSH_PORT:-4043}"
EMU_KEY="$(expand_tilde "${EMU_KEY:-$EMU_DIR/build/ssh/id_ed25519}")"
EMU_UPDATE_BIN="$(expand_tilde "${EMU_UPDATE_BIN:-}")"

require_kindle_host() {
  if [ -z "${KINDLE_HOST:-}" ]; then
    printf 'KINDLE_HOST is not set. Copy .env.example to .env and edit it.\n' >&2
    exit 2
  fi
}

use_emulator() {
  KINDLE_HOST="$EMU_HOST"
  KINDLE_PORT="$EMU_SSH_PORT"
  KINDLE_USER="$EMU_USER"
  KINDLE_KEY="$EMU_KEY"
}

ensure_key() {
  if [ -z "${KINDLE_KEY:-}" ] && [ -n "${WIN_SSH_KEY:-}" ] && [ -f "$WIN_SSH_KEY" ]; then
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
