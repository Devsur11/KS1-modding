#!/bin/bash
set -eu
echo "=== disk ==="
df -h "$HOME" | tail -1
echo "=== host deps ==="
sudo dnf install -y ninja-build meson glib2-devel pixman-devel zlib-devel \
  libffi-devel e2fsprogs zstd perl make dtc python3-pip 2>&1 | tail -2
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
if [ ! -d "$HOME/eink-emulator/.git" ]; then
  git clone https://github.com/katadelos/eink-emulator.git "$HOME/eink-emulator"
fi
cd "$HOME/eink-emulator"
git pull --ff-only || true
git submodule update --init --depth 1 qemu 2>&1 | tail -2
echo "=== models ==="
./eink models 2>&1 | grep -i -A2 scribe || ./eink models 2>&1 | head -20
