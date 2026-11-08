#!/bin/bash
set -eu
cd "$HOME/kppmods"
echo "=== clean (compiler changed) ==="
rm -rf build/kindlehf dist/kindlehf
echo "=== rebuilding with bootlin glibc-2.35 toolchain ==="
bash /mnt/c/Users/<you>/Desktop/kindle-modding/build-kindlehf.sh --target kindlehf
echo "=== max glibc needed across payload ==="
max=""
for f in dist/kindlehf/usr/bin/kppmod dist/kindlehf/usr/lib/kppmods/abi0/libkppmods-host.so dist/kindlehf/usr/lib/kppmods/extensions/org.kppmods.statusbar/lib/libkppmods-statusbar.so dist/kindlehf/usr/lib/kppmods/extensions/fake-registration/lib/libkppmods-fake-registration.so; do
  v=$(readelf -V "$f" 2>/dev/null | grep -o "GLIBC_[0-9.]*" | sort -uV | tail -1)
  echo "$v  $f"
done
file dist/kindlehf/usr/bin/kppmod
