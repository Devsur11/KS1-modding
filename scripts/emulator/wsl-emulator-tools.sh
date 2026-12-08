#!/bin/bash
# Install the kindletool binary plus the stdin-safe wrapper used by the runner.
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
KT_BIN="$(find "$HOME/kindletool" -name kindletool -type f -executable 2>/dev/null | head -1)"
[ -n "$KT_BIN" ] || { echo "build kindletool first (scripts/emulator/wsl-emulator-setup.sh)" >&2; exit 1; }
mkdir -p "$HOME/bin"
cp -f "$KT_BIN" "$HOME/bin/kindletool.real"
cp -f "$HERE/../tools/wsl-kindletool-wrapper.sh" "$HOME/bin/kindletool"
chmod +x "$HOME/bin/kindletool" "$HOME/bin/kindletool.real"
export PATH="$HOME/bin:$PATH"
echo "=== kindletool wrapper ==="
head -2 "$HOME/bin/kindletool"
kindletool --help 2>&1 | head -3 || true
echo "=== qemu submodule (this downloads ~1 GB, takes a while) ==="
cd "$EMU_DIR"
git submodule update --init --depth 1 qemu 2>&1 | tail -2
ls qemu/configure 2>&1
echo "=== models ==="
./eink models 2>&1 | grep -i -B1 -A3 scribe-1 || ./eink models 2>&1 | head -30
