#!/bin/bash
set -eu
TCDIR="$HOME/toolchains/armv7-eabihf--glibc--stable-2022.08-1"
PFX="arm-buildroot-linux-gnueabihf"
HF="$HOME/kindle-toolchain/arm-kindlehf-linux-gnueabihf"
[ -x "$TCDIR/bin/$PFX-gcc" ] || { echo "bootlin toolchain missing at $TCDIR" >&2; exit 1; }
rm -rf "$HF"
mkdir -p "$HF/bin"
echo "wiring kindlehf -> bootlin $PFX (gcc 11.3, glibc 2.35)"
for t in gcc g++ cpp; do
  printf '#!/bin/sh\nexec "%s/bin/%s-%s" "$@"\n' "$TCDIR" "$PFX" "$t" > "$HF/bin/arm-kindlehf-linux-gnueabihf-$t"
  chmod +x "$HF/bin/arm-kindlehf-linux-gnueabihf-$t"
done
for t in ar as ld nm objcopy objdump ranlib readelf strip addr2line elfedit gcov gcov-dump gcov-tool c++filt size strings; do
  if [ -e "$TCDIR/bin/$PFX-$t" ]; then
    ln -sf "$TCDIR/bin/$PFX-$t" "$HF/bin/arm-kindlehf-linux-gnueabihf-$t"
  fi
done
for t in gcc-ar gcc-nm gcc-ranlib; do
  if [ -e "$TCDIR/bin/$t" ]; then ln -sf "$TCDIR/bin/$t" "$HF/bin/arm-kindlehf-linux-gnueabihf-$t"; fi
  if [ -e "$TCDIR/bin/$PFX-$t" ]; then ln -sf "$TCDIR/bin/$PFX-$t" "$HF/bin/arm-kindlehf-linux-gnueabihf-$t"; fi
done
echo "=== hello world ==="
cat > /tmp/hello.cc <<'EOF'
#include <cstdio>
int main(){ std::puts("hello kindle"); return 0; }
EOF
"$HF/bin/arm-kindlehf-linux-gnueabihf-g++" -march=armv7-a -mfpu=neon -mfloat-abi=hard /tmp/hello.cc -o /tmp/hello-hf
file /tmp/hello-hf
echo "=== glibc needed ==="
readelf --version-needed /tmp/hello-hf 2>/dev/null | grep -o "GLIBC_[0-9.]*" | sort -uV | tail -5
echo "root: $HF"
