#!/bin/bash
set -eu
export PATH="$HOME/bin:$PATH"
cd ~/eink-emulator
echo "=== fetch qemu branch tip ==="
git -C .git/modules/qemu fetch --depth 1 origin eink-emulator 2>&1 | tail -2
echo "=== checkout tip in submodule ==="
git -C qemu checkout -q b75b93cdc82d60d8c3f844dd114fd38dfb481df5
ls qemu/configure
echo "=== record tip locally (upstream pin is stale) ==="
git add qemu
git -c user.name=kindle-modding -c user.email=kindle-modding@localhost \
  commit -qm "runner: qemu at eink-emulator branch tip b75b93c (upstream pin 0b90580 is orphaned)"
echo "=== models ==="
./eink models 2>&1 | grep -i -A3 scribe-1
echo "=== import scribe 5.20.1 ==="
./eink import /mnt/c/Users/<you>/Downloads/update_kindle_scribe_5.20.1.bin --model kindle-scribe-1 2>&1 | tail -5
echo IMPORT-DONE
