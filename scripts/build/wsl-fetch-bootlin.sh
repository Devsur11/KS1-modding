#!/bin/bash
set -eu
echo "=== stopping koxtoolchain source build (using prebuilt instead) ==="
pkill -f gen-tc.sh || true
pkill -f crosstool-ng || true
pkill -f ct-ng || true
sleep 2
echo "=== downloading Bootlin armv7 hard-float, glibc 2.35, gcc 11.3 ==="
mkdir -p "$HOME/toolchains" && cd "$HOME/toolchains"
URL="https://toolchains.bootlin.com/downloads/releases/toolchains/armv7-eabihf/tarballs/armv7-eabihf--glibc--stable-2022.08-1.tar.bz2"
if [ ! -f armv7-eabihf--glibc--stable-2022.08-1.tar.bz2 ]; then
  curl -fL --retry 3 "$URL" -o armv7-eabihf--glibc--stable-2022.08-1.tar.bz2
fi
ls -l armv7-eabihf--glibc--stable-2022.08-1.tar.bz2
echo "=== extracting ==="
tar xjf armv7-eabihf--glibc--stable-2022.08-1.tar.bz2
TCDIR="$HOME/toolchains/armv7-eabihf--glibc--stable-2022.08-1"
ls "$TCDIR/bin" | head -20
echo "=== sysroot ==="
ls "$TCDIR" | head
"$TCDIR/bin/"*-gcc --version | head -1
