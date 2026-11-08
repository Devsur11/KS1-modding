#!/bin/bash
set -eu
# Create kppmods-compatible toolchain roots from Fedora/COPR ARM toolchain.
# kindlehf (hardfloat) works now. kindlepw2 (softfloat) reuses same compiler
# with -mfloat-abi=softfp until exact koxtoolchain is built (see build-koxtoolchain.sh).
ROOT="$HOME/kindle-toolchain"
HF="$ROOT/arm-kindlehf-linux-gnueabihf"
PW2="$ROOT/arm-kindlepw2-linux-gnueabi"
mkdir -p "$HF/bin" "$PW2/bin"
echo "linking kindlehf -> /usr/bin/arm-linux-gnueabihf-*"
for t in gcc g++ cpp ar as ld nm objcopy objdump ranlib readelf strip addr2line elfedit gcov gcov-dump gcov-tool gfortran; do
  if [ -e "/usr/bin/arm-linux-gnueabihf-$t" ]; then
    ln -sf "/usr/bin/arm-linux-gnueabihf-$t" "$HF/bin/arm-kindlehf-linux-gnueabihf-$t"
  fi
done
# gcc-ar / gcc-nm / gcc-ranlib variants
for t in gcc-ar gcc-nm gcc-ranlib; do
  if [ -e "/usr/bin/arm-linux-gnueabihf-$t" ]; then
    ln -sf "/usr/bin/arm-linux-gnueabihf-$t" "$HF/bin/arm-kindlehf-linux-gnueabihf-$t"
  fi
done
echo "linking kindlepw2 (compat, softfp flag comes from cmake) -> same HF compiler"
for t in gcc g++ cpp ar as ld nm objcopy objdump ranlib readelf strip addr2line elfedit; do
  if [ -e "/usr/bin/arm-linux-gnueabihf-$t" ]; then
    ln -sf "/usr/bin/arm-linux-gnueabihf-$t" "$PW2/bin/arm-kindlepw2-linux-gnueabi-$t"
  fi
done
echo "=== test compile kindlehf ==="
cat > /tmp/hello.cc <<'EOF'
#include <cstdio>
int main(){ std::puts("hello kindle"); return 0; }
EOF
"$HF/bin/arm-kindlehf-linux-gnueabihf-g++" -march=armv7-a -mfpu=neon -mfloat-abi=hard /tmp/hello.cc -o /tmp/hello-hf
file /tmp/hello-hf
echo "=== roots ==="
ls "$HF/bin" | head
ls "$PW2/bin" | head
echo "KPPMODS_TOOLCHAIN_ROOT HF=$HF"
echo "KPPMODS_TOOLCHAIN_ROOT PW2=$PW2"
