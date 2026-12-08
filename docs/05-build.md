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
| `epub/` | Separate packaging (`packaging/stage.py`, `epub.install`, `prepare.sh`); it is not a normal UI extension. See [07-extensions.md](07-extensions.md#epub). |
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

## 5.3 Build commands

**Windows:**

```powershell
.\scripts\windows\Build-Kindlehf.ps1 -SyncFromWindows
```

**WSL/Linux:**

```sh
cd /mnt/c/Users/<you>/<path>/kindle-modding
bash scripts/build/build-kindlehf.sh --sync-from-windows
```

First build only:

```sh
bash scripts/build/build-kindlehf.sh --sync-from-windows --clean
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

## 5.4 What the build does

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

## 5.5 Output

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

## 5.6 Verify the payload

```sh
file ~/kppmods/dist/kindlehf/usr/bin/kppmod
readelf -V ~/kppmods/dist/kindlehf/usr/bin/kppmod | grep -o 'GLIBC_[0-9.]*' | sort -uV | tail
ls ~/kppmods/dist/kindlehf/usr/lib/kppmods/extensions
```

Expect an ARM hard-float ELF, GLIBC at or below 2.35, and 16 extension
directories. A missing `usr/share/kppmods` means the build was interrupted;
rebuild with `--clean`.

## 5.7 IPK packaging (optional, not used by this workspace)

`kppmods/tools/packaging/release.py --sdk <path>` produces installable IPKs,
but it requires the private eink-sdk checkout (`support/scripts/build-opkg`,
host `patchelf`, firmware ELF policy). That SDK is not part of this
repository.

The deploy path in [06-deploy.md](06-deploy.md) copies the payload directly and
regenerates the link manifest, so IPK packaging is not required. If you want
the opkg route, use the feed package (see
[04-device-sdk.md](04-device-sdk.md#44-optional-install-the-upstream-kppmods-bundle))
or obtain the private SDK separately.

## 5.8 Adding an extension

1. Create `kppmods/extensions/<name>/manifest.json` and its UI/native sources.
2. Add `<name>` to the `extensions` array in `kppmods/release.json`.
3. Rebuild with `--sync-from-windows`.

Because `kppmods` is a submodule pinned to a branch, commit the change in the
submodule and push it to the fork, then commit the new gitlink in this repo.
See [10-reference.md](10-reference.md#101-submodule-workflow).

## 5.9 Browser workbench (no device)

UI work can be previewed without building ARM code:

```sh
cd kppmods
npm run dev -- --package scribe-toolkit
# open http://127.0.0.1:4173
```

This uses Node 24 and localStorage for settings. It does not exercise native
patches or real LIPC calls; always verify those on the device or emulator.
