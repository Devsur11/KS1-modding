#!/bin/bash
# Pin the emulator's QEMU submodule to the eink-emulator branch tip.
#
# Upstream .gitmodules still points at 0b90580, which no longer exists; the
# runner keeps a local commit for b75b93c instead. Run this once after cloning.
set -eu
export PATH="$HOME/bin:$PATH"
cd "$HOME/eink-emulator"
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

# Import a stock firmware image only when one is supplied explicitly.
if [ -n "${EMU_UPDATE_BIN:-}" ]; then
  echo "=== import $EMU_UPDATE_BIN ==="
  ./eink import "$EMU_UPDATE_BIN" --model kindle-scribe-1 2>&1 | tail -5
else
  echo "No EMU_UPDATE_BIN set; skipping firmware import."
  echo "Re-run with: EMU_UPDATE_BIN=/path/to/update_kindle_scribe_5.20.3.bin $0"
fi
echo IMPORT-DONE
