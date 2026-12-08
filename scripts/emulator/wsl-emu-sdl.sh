#!/bin/bash
# Rebuild emulator QEMU with SDL display support.
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
sudo dnf install -y SDL2-devel 2>&1 | tail -2
cd "$EMU_DIR"
rm -f qemu/build/build.ninja
export PATH="$HOME/bin:$PATH"
python3 -c "from eink_emulator import qemu; qemu.build()"
./qemu/build/qemu-system-aarch64 -display help 2>&1 | head -8
echo SDL-BUILD-DONE
