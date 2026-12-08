#!/bin/bash
# Pin the emulator's QEMU submodule to the eink-emulator branch tip.
#
# Upstream .gitmodules still points at 0b90580, which no longer exists; the
# runner keeps a local commit for b75b93c instead. Run this once after cloning.
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"
export PATH="$HOME/bin:$PATH"
cd "$EMU_DIR"
echo "=== fetch qemu branch tip ==="
git -C .git/modules/qemu fetch --depth 1 origin eink-emulator 2>&1 | tail -2
echo "=== checkout tip in submodule ==="
git -C qemu checkout -q b75b93cdc82d60d8c3f844dd114fd38dfb481df5
ls qemu/configure
echo "=== record tip locally (upstream pin is stale) ==="
git add qemu
git -c user.name=Devsur -c user.email=156891301+Devsur11@users.noreply.github.com \
  commit -qm "runner: qemu at eink-emulator branch tip b75b93c (upstream pin 0b90580 is orphaned)"
echo "=== models ==="
./eink models 2>&1 | grep -i -A3 scribe-1
echo QEMU-TIP-DONE
