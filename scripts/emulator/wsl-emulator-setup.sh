#!/bin/bash
# First-time emulator host setup: dependencies, kindletool, runner clone.
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
echo "=== disk ==="
df -h "$HOME" | tail -1
echo "=== host deps ==="
sudo dnf install -y ninja-build meson glib2-devel pixman-devel zlib-devel \
  libffi-devel e2fsprogs zstd perl make dtc python3-pip 2>&1 | tail -2
echo "=== submodule URL rewrite (QEMU uses SSH) ==="
git config --global url.https://github.com/.insteadOf git@github.com:
echo "=== kindletool ==="
if ! command -v kindletool >/dev/null; then
  rm -rf "$HOME/kindletool"
  git clone --depth 1 https://github.com/NiLuJe/KindleTool.git "$HOME/kindletool"
  make -C "$HOME/kindletool" 2>&1 | tail -3
  KT_BIN="$(find "$HOME/kindletool" -name kindletool -type f -executable | head -1)"
  [ -n "$KT_BIN" ] || { echo "kindletool binary not found" >&2; exit 1; }
  sudo install -m 755 "$KT_BIN" /usr/local/bin/kindletool
fi
kindletool --help 2>&1 | head -3 || kindletool 2>&1 | head -3
echo "=== eink checkout (WSL-native) ==="
if [ ! -d "$EMU_DIR/.git" ]; then
  git clone https://github.com/katadelos/eink-emulator.git "$EMU_DIR"
fi
cd "$EMU_DIR"
git pull --ff-only || true
git submodule update --init --depth 1 qemu 2>&1 | tail -2
echo "=== models ==="
./eink models 2>&1 | grep -i -A2 scribe || ./eink models 2>&1 | head -20
