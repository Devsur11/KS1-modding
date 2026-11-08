#!/bin/bash
set -eu
KT_BIN="$(find "$HOME/kindletool" -name kindletool -type f -executable 2>/dev/null | head -1)"
[ -n "$KT_BIN" ] || { echo "build kindletool first" >&2; exit 1; }
mkdir -p "$HOME/bin"
cp -f "$KT_BIN" "$HOME/bin/kindletool"
export PATH="$HOME/bin:$PATH"
kindletool --help 2>&1 | head -3 || true
echo "=== qemu submodule (this downloads ~1GB, takes a while) ==="
cd "$HOME/eink-emulator"
git submodule update --init --depth 1 qemu 2>&1 | tail -2
ls qemu/configure 2>&1
echo "=== models ==="
./eink models 2>&1 | grep -i -B1 -A3 scribe-1 || ./eink models 2>&1 | head -30
