# 5. Build

The build produces a `kindlehf` payload containing the KPP runtime, the native
host, and the extensions listed in `kppmods/release.json`.

## 5.1 What gets built

`release.json` currently lists 16 extensions:

```text
ui-host, launcher, mod-manager, kindle-package-manager, custom-icons,
quick-settings, quick-tools, system-tools, statusbar, status-items,
fake-registration, antidox, hide-help, hide-legal, scribe-toolkit,
browser-downloads
```

Two directories under `kppmods/extensions/` are intentionally not in that
list:

| Directory | Why |
| --- | --- |
| `epub/` | Separate packaging (`packaging/stage.py`, `epub.install`, `prepare.sh`); it is not a normal UI extension. See [07-extensions.md](07-extensions.md#710-epub). |
| `navigation-labels/` | Empty placeholder; nothing to build. |

## 5.2 Source of truth vs build mirror

- `kppmods/` (submodule) is the canonical source.
- The build runs in a WSL-native mirror, configured by `LINUX_SRC` in `.env`
  (default `~/kppmods`), because compiling over `/mnt/c` is slow and breaks on
  some tooling.
- `--sync-from-windows` copies the submodule into the mirror before building.
  Use it after editing source on Windows. Without it, the mirror is built as-is.

The mirror and the submodule are deliberately separate; do not commit the
mirror.

## 5.3 First build

Run this once, with `--clean`, after the toolchain is installed.

**WSL/Linux:**

```sh
cd /mnt/c/Users/<you>/<path>/kindle-modding
bash scripts/build/build-kindlehf.sh --sync-from-windows --clean
```

**Windows:**

```powershell
.\scripts\windows\Build-Kindlehf.ps1 -SyncFromWindows -Clean
```

**Success:** the command ends with `OK: .../dist/kindlehf`; 5.7 verifies the
payload.

## 5.4 Rebuild after a change

Use the same command without `--clean` (much faster):

**WSL/Linux:**

```sh
bash scripts/build/build-kindlehf.sh --sync-from-windows
```

**Windows:**

```powershell
.\scripts\windows\Build-Kindlehf.ps1 -SyncFromWindows
```

Options:

| Flag | Effect |
| --- | --- |
| `--target kindlehf` | Hard-float payload for the Scribe (default) |
| `--target kindlepw2` | Soft-float legacy target |
| `--core-only` | Skip UI extensions; runtime + hosts only |
| `--clean` | Remove `build/<target>` and `dist/<target>` first |
| `--sync-from-windows` | rsync `kppmods/` → `~/kppmods` before building |

`Build-Kindlehf.ps1` maps to the same flags (`-Target`, `-CoreOnly`, `-Clean`,
`-SyncFromWindows`).

## 5.5 What the build does

1. Resolves the toolchain (`~/x-tools` first, then `~/kindle-toolchain`).
2. Clones `KPPMODS_URL` into `~/kppmods` if the mirror is missing.
3. Optionally rsyncs the submodule into the mirror.
4. Runs `tools/build/init-dependencies.sh`: initializes the vendored Boost,
   OpenLIPC, utf8-cpp, Hermes decoder and react-kindle submodules.
5. Runs `npm ci` (Node 24 required).
6. Configures CMake with the target preset and builds UI + native code.
7. Installs into `dist/<target>`.

The UI build uses the kppmods toolkit plus `react-kindle`; the native build
uses the ARM cross-toolchain from [03-toolchain.md](03-toolchain.md).

## 5.6 Output

```text
~/kppmods/dist/kindlehf/
├─ usr/bin/kppmod
├─ usr/bin/kppmods-start
├─ usr/lib/kppmods/
│  ├─ abi0/libkppmods-host.so
│  ├─ abi1/libkppmods-host.so
│  ├─ libkppmods-framework-exec.so
│  └─ extensions/<id>/...
├─ usr/share/kppmods/         upstart units, kppmods.sh, kppmods-mntus
└─ usr/share/licenses/kppmods/
```

The Windows path is the same mirror through the WSL share, for example
`\\wsl$\<WSL_DISTRO>\home\<you>\kppmods\dist\kindlehf`.

The deploy script reads `DIST_HF` / `DIST_PW2` from
`scripts/lib/kindle-env.sh`; override them when the mirror lives elsewhere.

## 5.7 Verify the payload

```sh
file ~/kppmods/dist/kindlehf/usr/bin/kppmod
readelf -V ~/kppmods/dist/kindlehf/usr/bin/kppmod | grep -o 'GLIBC_[0-9.]*' | sort -uV | tail
ls ~/kppmods/dist/kindlehf/usr/lib/kppmods/extensions
```

**Success:** an ARM hard-float ELF, GLIBC at or below 2.35, and 16 extension
directories. A missing `usr/share/kppmods` means the build was interrupted;
rebuild with `--clean`.

## 5.8 IPK packaging (optional)

`kppmods/tools/packaging/release.py --sdk <path>` produces installable IPKs,
but it requires the private eink-sdk checkout (`support/scripts/build-opkg`,
host `patchelf`, firmware ELF policy). That SDK is not part of this
repository. **Skip this on a first install.**

The deploy path in [06-deploy.md](06-deploy.md) copies the payload directly and
regenerates the link manifest, so IPK packaging is not required. If you want
the opkg route, use the feed package (see
[04-device-sdk.md](04-device-sdk.md#45-optional-install-the-upstream-kppmods-bundle))
or obtain the private SDK separately.

## 5.9 Next

Deploy the payload: [06-deploy.md](06-deploy.md). For extension development and
the browser workbench, see [11-development.md](11-development.md).
