# 10. Reference

## 10.1 Submodule workflow

Parent repository: `https://github.com/Devsur11/KS1-modding`.

| Path | URL | Branch / role |
| --- | --- | --- |
| `kppmods/` | `https://github.com/Devsur11/kppmods` | `feature/carafe-quick-settings` |
| `eink-opkg-beta/` | `https://github.com/katadelos/eink-opkg-beta` | `main` |
| `react-kindle/` | `https://github.com/katadelos/react-kindle` | `main` |
| `eink-emulator/` | `https://github.com/katadelos/eink-emulator` | `main` (optional) |

The parent repository records only commit IDs. Files inside a submodule belong
to that submodule's history.

### Initialize

```sh
git submodule update --init kppmods eink-opkg-beta react-kindle
git submodule update --init eink-emulator        # optional
```

### Check

```sh
git submodule status
```

`-` = not initialized, `+` = working tree differs from the recorded commit,
no prefix = clean and pinned.

### Update a pin

```sh
git -C kppmods fetch origin
git -C kppmods checkout <commit>
git add kppmods
git commit -m "kppmods: pin <commit>"
```

### Publish kppmods changes

The parent submodule points at the fork, not upstream. Changes must be pushed
there before anyone can clone:

```sh
git -C kppmods checkout feature/carafe-quick-settings
git -C kppmods add -A
git -C kppmods commit -m "describe the change"
git -C kppmods push -u fork feature/carafe-quick-settings
cd ..              # back to the workspace
git add kppmods
git commit -m "kppmods: update fork pin"
```

If `fork` is not configured:

```sh
git -C kppmods remote add fork https://github.com/Devsur11/kppmods
```

### Rules

- Never commit files that belong inside a submodule to the parent repo.
- Never commit `dist/`, `build/`, `backups/`, device dumps or credentials.
- Do not use `git clone --recursive`; the emulator needs the runner-specific
  QEMU commit.

## 10.2 Environment variables

All are optional; defaults live in `scripts/lib/kindle-env.sh`.

| Variable | Default | Meaning |
| --- | --- | --- |
| `KINDLE_HOST` | `<kindle-ip>` | Device address |
| `KINDLE_PORT` | `2222` | SSH port |
| `KINDLE_USER` | `root` | SSH user |
| `KINDLE_KEY` | `~/.ssh/id_ed25519_kindle` | SSH private key |
| `KINDLE_HOSTKEYS` | empty | Optional known-hosts file |
| `WIN_SSH_KEY` | `/mnt/c/Users/$USER/.ssh/id_ed25519_kindle` | Windows key copied into WSL |
| `WIN_ROOT` | repository root | Windows-visible checkout |
| `SUB_KPPMODS` | `$WIN_ROOT/kppmods` | Canonical submodule |
| `LINUX_SRC` | `~/kppmods` | WSL build mirror |
| `DIST_HF` | `$LINUX_SRC/dist/kindlehf` | kindlehf payload |
| `DIST_PW2` | `$LINUX_SRC/dist/kindlepw2` | kindlepw2 payload |
| `BACKUP_DIR` | `$WIN_ROOT/backups` | PC-side backups |
| `KPPMODS_URL` | fork URL | Clone source for the mirror |
| `TOOL_HF` / `TOOL_PW2` | `~/kindle-toolchain/...` | Wired toolchains |
| `XTOOLS_HF` / `XTOOLS_PW2` | `~/x-tools/...` | koxtoolchain output, preferred |
| `KPPMODS_TOOLCHAIN_ROOT` | set by build | CMake toolchain override |
| `WSL_DISTRO` | `FedoraLinux-44` | Distro used by PowerShell wrappers |
| `EMU_MACHINE` | `scribe1-5203dl` | Emulator instance |
| `EMU_SSH_PORT` | `4042` | Emulator SSH port |
| `EMU_WIFI_SSH_PORT` | `4043` | Emulator Wi-Fi SSH port |
| `EMU_UPDATE_BIN` | empty | Firmware image for emulator import |

## 10.3 Paths

### Host

| Path | Contents |
| --- | --- |
| `kppmods/` | Framework submodule |
| `eink-opkg-beta/` | Installer + feeds |
| `react-kindle/` | Toolkit submodule |
| `vendor/react-kindle-0.1.0.tgz` | Packed toolkit for standalone apps |
| `~/kppmods` | WSL build mirror |
| `~/kppmods/dist/<target>` | Build output |
| `~/kindle-toolchain/` | Bootlin-wired toolchains |
| `~/x-tools/` | koxtoolchain output |
| `~/eink-emulator` | Emulator runner (WSL) |
| `backups/` | PC-side backups (ignored) |
| `.cache/`, `out/` | Local scratch (ignored) |

### Device

| Path | Contents |
| --- | --- |
| `/mnt/us/.eink-sdk/control/` | `activate`, `env`, `run`, `package` |
| `/mnt/us/.eink-sdk/usr/` | Runtime, libraries, extensions |
| `/mnt/us/.eink-sdk/manifests/` | Link manifests |
| `/mnt/us/.eink-sdk/opkg/` | `opkg.conf`, status, lists |
| `/mnt/us/.eink-sdk/var/lib/kppmods/` | Settings/state |
| `/mnt/us/documents/kppmods.sh` | Library scriptlet |
| `/var/local/kindle-opkg/env` | opkg environment (after activate) |
| `/var/run/eink-sdk/` | Active links (RAM) |

## 10.4 Script index

### Windows entry points (`scripts/windows/`)

| Script | Usage |
| --- | --- |
| `Build-Kindlehf.ps1` | `.\Build-Kindlehf.ps1 [-Target kindlehf] [-CoreOnly] [-Clean] [-SyncFromWindows]` |
| `Kindle-Backup.ps1` | `.\Kindle-Backup.ps1 [-KindleHost H] [-Port P] [-User U] [-Key PATH]` |
| `Kindle-Deploy.ps1` | `.\Kindle-Deploy.ps1 [-KindleHost H] [-Port P] [-Target T] [-SkipBackup] [-Key PATH]` |
| `Emu-Graphical.ps1` | `.\Emu-Graphical.ps1 [-Machine NAME] [-SshPort 4042] [-WifiSshPort 4043]` |

### Build and host (`scripts/build/`)

| Script | Usage |
| --- | --- |
| `build-kindlehf.sh` | `[--target kindlehf\|kindlepw2] [--core-only] [--clean] [--sync-from-windows]` |
| `build-koxtoolchain.sh` | `[--target kindlehf\|kindlepw2\|both]` (30–90+ min) |
| `wsl-install-deps.sh` | No arguments; installs Fedora packages |
| `wsl-fetch-bootlin.sh` | Downloads Bootlin gcc 11.3 / glibc 2.35 |
| `wsl-wire-bootlin.sh` | Wires Bootlin to `~/kindle-toolchain/...` |
| `wsl-rebuild-bootlin.sh` | Clean rebuild + GLIBC report |
| `wsl-make-compat-toolchain.sh` | Fedora COPR compat links (compile checks only) |

### Device (`scripts/device/`)

| Script | Usage |
| --- | --- |
| `kindle-backup.sh` | `[--host H] [--port P] [--user U] [--key PATH] [--out DIR]` |
| `kindle-deploy.sh` | `[--host H] [--port P] [--user U] [--key PATH] [--target T] [--dist DIR] [--skip-backup] [--no-restart]` |
| `clear-kpp-crash-data.sh` | Install to `/mnt/us/documents`; `[--dry-run]` |

### Emulator (`scripts/emulator/`)

`wsl-emulator-setup.sh`, `wsl-emulator-tools.sh`,
`wsl-emulator-qemu-tip.sh`, `wsl-emu-sdl.sh`, `wsl-emu-check.sh`,
`wsl-emu-cli.sh`, `wsl-emu-diag.sh`, `wsl-emu-deepdiag.sh`,
`wsl-emu-kpp.sh`, `wsl-emu-ui.sh`, `wsl-emu-verify.sh`,
`wsl-emu-watchdog.sh`. See [08-emulator.md](08-emulator.md).

### Tools (`scripts/tools/`)

| Script | Usage |
| --- | --- |
| `convert-shot.py` | `convert-shot.py IN.ppm OUT.png` |
| `wsl-kindletool-wrapper.sh` | Installed as `~/bin/kindletool` by the emulator setup |

### Tests

```sh
python3 tests/test-clear-kpp-crash-data.py
```

Runs the deletion-boundary fixture in a temporary directory; it never touches a
Kindle.

## 10.5 Version pins

| Submodule | Commit | Notes |
| --- | --- | --- |
| `kppmods` | `897130d` | Fork branch `feature/carafe-quick-settings` |
| `eink-opkg-beta` | `dc1521b` | `main` |
| `react-kindle` | `158ba72` | `main` |
| `eink-emulator` | `d14ba32` | `main` (optional) |

Update this table when a pin changes.

## 10.6 File map

```text
docs/01-prerequisites.md     device/host/account requirements
docs/02-host-setup.md        WSL, Node, Python, clone
docs/03-toolchain.md         Bootlin/koxtoolchain, glibc rule
docs/04-device-sdk.md        eink-sdk/opkg bootstrap and activation
docs/05-build.md             build flags, mirror, output, IPK note
docs/06-deploy.md            backup, deploy, verify, rollback
docs/07-extensions.md        extension catalog and prerequisites
docs/08-emulator.md          optional QEMU loop
docs/09-troubleshooting.md   symptom → fix
docs/10-reference.md         this file
knowledge/                   dated engineering log + index
tests/                       offline fixtures
```
