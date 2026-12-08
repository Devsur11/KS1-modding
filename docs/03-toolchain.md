# 3. Cross-toolchain

The device is ARMv7 **hard-float** with glibc **2.35**. Every native binary you
deploy must be linked against a C library no newer than that. This is the
single most common cause of "works in the build, dies on the Kindle".

There are three supported ways to get a toolchain. Use the Bootlin route
unless you need period-correct glibc for an older firmware.

## 3.1 Bootlin hard-float (recommended)

`wsl-fetch-bootlin.sh` downloads the prebuilt ARMv7 hard-float toolchain
(gcc 11.3, glibc 2.35); `wsl-wire-bootlin.sh` exposes it under the name the
build expects.

```sh
bash scripts/build/wsl-fetch-bootlin.sh
bash scripts/build/wsl-wire-bootlin.sh
```

Result (the default in `.env.example`; set `TOOL_HF` in `.env` to change it):

```text
~/kindle-toolchain/arm-kindlehf-linux-gnueabihf/bin/arm-kindlehf-linux-gnueabihf-g++
```

Verify:

```sh
~/kindle-toolchain/arm-kindlehf-linux-gnueabihf/bin/arm-kindlehf-linux-gnueabihf-g++ --version
```

The wiring script also compiles a hello-world and prints the maximum
`GLIBC_*` symbol version it requires. It should be 2.35 or lower.

**Success:** the compiler reports gcc 11.3 and the hello-world needs no symbol
newer than `GLIBC_2.35`.

## 3.2 koxtoolchain (optional, skip on first install)

Use this when you need a specific firmware glibc (for example 5.16/5.18).
It builds crosstool-ng toolchains from source and takes 30–90+ minutes per
target. **Skip it on a first install**; Bootlin is enough for this device.

```sh
bash scripts/build/build-koxtoolchain.sh --target kindlehf
# or: --target kindlepw2, --target both
```

Output goes to `~/x-tools/arm-kindlehf-linux-gnueabihf`. `build-kindlehf.sh`
prefers `~/x-tools` automatically when it exists; remove or rename it to fall
back to Bootlin.

## 3.3 Fedora COPR compat toolchain (optional, compile checks only)

`wsl-make-compat-toolchain.sh` symlinks the distro ARM compiler into the
expected names. It is fine for a quick compile test, but the system glibc is
newer than the device. **Skip it on a first install; never deploy a binary
built this way** unless `readelf` proves the required GLIBC versions are
acceptable.

```sh
bash scripts/build/wsl-make-compat-toolchain.sh
```

## 3.4 The glibc rule

Check any binary before deploying:

```sh
readelf -V path/to/binary | grep -o 'GLIBC_[0-9.]*' | sort -uV | tail
```

| Result | Action |
| --- | --- |
| Highest symbol ≤ 2.35 | Safe for this device |
| 2.36 or newer | Rebuild with Bootlin/koxtoolchain; do not deploy |
| Empty output | Static binary or not an ELF; inspect with `file` |

The current payload tops out at `GLIBC_2.34`, leaving one version of headroom
below the device's 2.35. Keep it that way when adding native code.

## 3.5 Where the paths live

All path overrides are set in `.env` and read by
`scripts/lib/kindle-env.sh`:

| Variable | Default | Meaning |
| --- | --- | --- |
| `TOOL_HF` | `~/kindle-toolchain/arm-kindlehf-linux-gnueabihf` | Bootlin-compatible kindlehf toolchain |
| `TOOL_PW2` | `~/kindle-toolchain/arm-kindlepw2-linux-gnueabi` | soft-float companion |
| `XTOOLS_HF` | `~/x-tools/arm-kindlehf-linux-gnueabihf` | koxtoolchain output, preferred |
| `XTOOLS_PW2` | `~/x-tools/arm-kindlepw2-linux-gnueabi` | koxtoolchain output, preferred |
| `KPPMODS_TOOLCHAIN_ROOT` | set by the build | Explicit override for CMake |

`kindlepw2` targets the older soft-float Kindles. This workspace deploys
`kindlehf`; the pw2 path exists so the same scripts can build the other target.

## 3.6 Next

Put the SDK on the device: [04-device-sdk.md](04-device-sdk.md).
