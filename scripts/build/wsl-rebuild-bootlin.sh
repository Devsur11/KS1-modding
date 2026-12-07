#!/bin/bash
# Clean rebuild with the Bootlin glibc-2.35 toolchain, then print the maximum
# GLIBC symbol version required by the payload.
set -eu
HERE="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/../lib/kindle-env.sh"

cd "$LINUX_SRC"
echo "=== clean (compiler changed) ==="
rm -rf build/kindlehf dist/kindlehf
echo "=== rebuilding with the Bootlin glibc-2.35 toolchain ==="
bash "$HERE/build-kindlehf.sh" --target kindlehf
echo "=== max glibc needed across payload ==="
for f in dist/kindlehf/usr/bin/kppmod \
         dist/kindlehf/usr/lib/kppmods/abi0/libkppmods-host.so \
         dist/kindlehf/usr/lib/kppmods/extensions/org.kppmods.statusbar/lib/libkppmods-statusbar.so \
         dist/kindlehf/usr/lib/kppmods/extensions/fake-registration/lib/libkppmods-fake-registration.so; do
  v=$(readelf -V "$f" 2>/dev/null | grep -o "GLIBC_[0-9.]*" | sort -uV | tail -1)
  echo "$v  $f"
done
file dist/kindlehf/usr/bin/kppmod
