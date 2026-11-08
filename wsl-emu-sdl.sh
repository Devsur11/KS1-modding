#!/bin/bash
# Rebuild emulator QEMU with SDL display support.
set -eu
sudo dnf install -y SDL2-devel 2>&1 | tail -2
cd "$HOME/eink-emulator"
rm -f qemu/build/build.ninja
export PATH="$HOME/bin:$PATH"
python3 -c "from eink_emulator import qemu; qemu.build()"
./qemu/build/qemu-system-aarch64 -display help 2>&1 | head -8
echo SDL-BUILD-DONE
