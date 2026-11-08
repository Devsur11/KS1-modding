#!/bin/bash
# Cross-compile kppmods for Kindle ARM in WSL.
# Usage: build-kindlehf.sh [--target kindlehf|kindlepw2] [--core-only] [--clean] [--sync-from-windows]
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/kindle-env.sh"
TARGET="kindlehf"
CORE_ONLY=0
CLEAN=0
SYNC=0
while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="$2"; shift 2;;
    --target=*) TARGET="${1#--target=}"; shift;;
    kindlepw2|kindlehf) TARGET="$1"; shift;;
    --core-only) CORE_ONLY=1; shift;;
    --clean) CLEAN=1; shift;;
    --sync-from-windows) SYNC=1; shift;;
    -h|--help) sed -n '2,3p' "$0"; exit 0;;
    *) echo "unknown arg: $1" >&2; exit 2;;
  esac
done
if [ "$TARGET" != "kindlehf" ] && [ "$TARGET" != "kindlepw2" ]; then
  echo "target must be kindlehf or kindlepw2" >&2; exit 2
fi
ROOT="$(toolchain_for "$TARGET")"
if [ ! -x "$ROOT/bin/"*"-g++" ]; then
  echo "toolchain missing at $ROOT" >&2
  echo "run build-koxtoolchain.sh or wsl-make-compat-toolchain.sh first" >&2
  exit 1
fi
export KPPMODS_TOOLCHAIN_ROOT="$ROOT"
echo "target:   $TARGET"
echo "toolchain:$ROOT"
echo "source:   $LINUX_SRC"
if [ ! -d "$LINUX_SRC/.git" ]; then
  echo "cloning kppmods to $LINUX_SRC"
  git clone https://github.com/katadelos/kppmods.git "$LINUX_SRC"
fi
if [ "$SYNC" = 1 ]; then
  echo "syncing Windows edits (extensions, ui, src, include, cmake, tools, packaging) to WSL"
  rsync -a --delete --exclude=.git --exclude=node_modules --exclude=build --exclude=dist --exclude=vendor \
    "$WIN_ROOT/kppmods/" "$LINUX_SRC/"
fi
cd "$LINUX_SRC"
if [ "$CLEAN" = 1 ]; then rm -rf "build/$TARGET" "dist/$TARGET"; fi
bash tools/build/init-dependencies.sh
npm ci
if [ "$CORE_ONLY" = 1 ]; then
  cmake --preset "$TARGET" -DKPPMODS_BUILD_UI=OFF
else
  cmake --preset "$TARGET" -DKPPMODS_BUILD_UI=ON
fi
cmake --build --preset "$TARGET"
cmake --install "build/$TARGET"
echo "OK: $LINUX_SRC/dist/$TARGET"
echo "Windows path: \\\\wsl\$\\FedoraLinux-44\\home\\<you>\\kppmods\\dist\\$TARGET"
file "dist/$TARGET/usr/bin/kppmod"
