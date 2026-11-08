#!/bin/bash
# Build exact Kindle toolchains with koxtoolchain (crosstool-ng).
# Provides period-correct glibc for firmware 5.16/5.18 (glibc 2.12/2.19),
# unlike the Fedora COPR compat toolchain (gcc 16 / new glibc) which is
# fine for compile checks but may fail old-firmware runtime/IPK ELF policy.
# Usage: build-koxtoolchain.sh [--target kindlehf|kindlepw2|both]
# Takes 30-90+ min. Output: ~/x-tools/arm-kindlehf-linux-gnueabihf etc.
set -eu
TARGET="both"
while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="$2"; shift 2;;
    --target=*) TARGET="${1#--target=}"; shift;;
    kindlehf|kindlepw2|both) TARGET="$1"; shift;;
    -h|--help) sed -n '2,7p' "$0"; exit 0;;
    *) echo "unknown arg: $1" >&2; exit 2;;
  esac
done
cd "$HOME"
if [ ! -d koxtoolchain ]; then git clone https://github.com/koreader/koxtoolchain.git; fi
cd koxtoolchain
git pull --ff-only || true
build_one() {
  echo "=== building $1 (this takes a long time) ==="
  ./gen-tc.sh "$1"
}
if [ "$TARGET" = "both" ]; then
  build_one kindlehf
  build_one kindlepw2
else
  build_one "$TARGET"
fi
echo "=== x-tools ==="
ls "$HOME/x-tools" || true
for p in "$HOME/x-tools/"*/bin/*-g++; do echo "$p"; done
echo "Done. build-kindlehf.sh auto-prefers ~/x-tools toolchains when present."
