# 10. Reference

## 10.1 Submodule workflow

Parent repository: `https://github.com/Devsur11/KS1-modding`.

| Path | URL | Branch / role |
| --- | --- | --- |
| `kppmods/` | `https://github.com/Devsur11/kppmods` | `main` |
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
git -C kppmods switch main
git -C kppmods add -A
git -C kppmods commit -m "describe the change"
git -C kppmods push fork main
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

All configuration lives in `.env` at the repository root. Copy the committed
template once:

```sh
cp .env.example .env
```

`.env` is ignored by Git. `.env.example` documents every value and is the file
to read when in doubt. The loader strips CRLF, so a Windows-saved `.env` is
fine.

| Variable | Required | Example / default | Meaning |
| --- | --- | --- | --- |
| `KINDLE_HOST` | **yes** | `192.168.1.50` | Device address; no scheme |
| `KINDLE_PORT` | no | `22` | SSH port: 22 for stock/ordinary SSH, 2222 for USBnet or KOReader dropbear |
| `KINDLE_USER` | no | `root` | SSH user |
| `KINDLE_KEY` | no | `~/.ssh/id_ed25519` | Private key; `/mnt/c/...` keys are staged with mode 600 |
| `WIN_SSH_KEY` | no | empty | Optional Windows-side key used when `KINDLE_KEY` is missing |
| `KINDLE_HOSTKEYS` | no | empty | Optional known-hosts file |
| `KINDLE_ENV_FILE` | no | `<repo>/.env` | Load a different env file |
| `WSL_DISTRO` | **yes** | `FedoraLinux-44` (recommended) | Distro used by the PowerShell wrappers |
| `KPPMODS_URL` | no | `https://github.com/Devsur11/kppmods` | Clone source for the build mirror (the fork with the custom extensions) |
| `LINUX_SRC` | no | `~/kppmods` | WSL-native build mirror |
| `DIST_HF` | no | `$LINUX_SRC/dist/kindlehf` | kindlehf payload |
| `DIST_PW2` | no | `$LINUX_SRC/dist/kindlepw2` | kindlepw2 payload |
| `BACKUP_DIR` | no | `<repo>/backups` | PC-side backups |
| `TOOL_HF` / `TOOL_PW2` | no | `~/kindle-toolchain/...` | Wired toolchains |
| `XTOOLS_HF` / `XTOOLS_PW2` | no | `~/x-tools/...` | koxtoolchain output, preferred |
| `KPPMODS_TOOLCHAIN_ROOT` | no | set by build | CMake toolchain override |
| `EMU_DIR` | no | `~/eink-emulator` | Emulator runner (WSL) |
| `EMU_MACHINE` | no | `scribe1-demo` | Emulator instance name |
| `EMU_MODEL` | no | `kindle-scribe-1` | Model used by `eink create` |
| `EMU_PROFILE` | no | `dvt` | Hardware profile used by `eink create` |
| `EMU_FIRMWARE` | no | `5.20.3` | Firmware version used by `eink create` |
| `EMU_USER` | no | `root` | Emulator SSH user |
| `EMU_HOST` | no | `127.0.0.1` | Emulator address |
| `EMU_SSH_PORT` | no | `4042` | Emulator SSH port |
| `EMU_WIFI_SSH_PORT` | no | `4043` | Emulator Wi-Fi SSH port |
| `EMU_KEY` | no | `$EMU_DIR/build/ssh/id_ed25519` | Emulator key |
| `EMU_UPDATE_BIN` | no | empty | Firmware image for `eink import` |
| `WIN_ROOT` | derived | repository root | Windows-visible checkout |
| `SUB_KPPMODS` | derived | `$WIN_ROOT/kppmods` | Canonical submodule |

Precedence: `.env` overrides ambient environment variables; command-line flags
override `.env` for one run. Use `.env` for anything persistent.

Scripts that need a device stop with a clear message when `KINDLE_HOST` is
empty:

```text
KINDLE_HOST is not set. Copy .env.example to .env and edit it.
```

## 10.3 Paths

### Host

| Path | Contents |
| --- | --- |
| `kppmods/` | Framework submodule |
| `eink-opkg-beta/` | Installer + feeds |
| `react-kindle/` | Toolkit submodule |
| `vendor/react-kindle-0.1.0.tgz` | Packed toolkit for standalone apps |
| `.env` | Local configuration (ignored); `.env.example` is the template |
| `LINUX_SRC` (default `~/kppmods`) | WSL build mirror |
| `DIST_HF` / `DIST_PW2` | Build output (default `$LINUX_SRC/dist/<target>`) |
| `TOOL_HF` / `TOOL_PW2` | Bootlin-wired toolchains |
| `XTOOLS_HF` / `XTOOLS_PW2` | koxtoolchain output |
| `EMU_DIR` (default `~/eink-emulator`) | Emulator runner (WSL) |
| `BACKUP_DIR` (default `backups/`) | PC-side backups (ignored) |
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
| `Kindle-Backup.ps1` | `.\Kindle-Backup.ps1 [-KindleHost H] [-Port P] [-User U] [-Key PATH]` (defaults from `.env`) |
| `Kindle-Deploy.ps1` | `.\Kindle-Deploy.ps1 [-KindleHost H] [-Port P] [-Target T] [-SkipBackup] [-Key PATH]` (defaults from `.env`) |
| `Emu-Graphical.ps1` | `.\Emu-Graphical.ps1 [-Machine NAME] [-SshPort N] [-WifiSshPort N]` (defaults from `.env`) |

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
| `kindle-backup.sh` | `[--host H] [--port P] [--user U] [--key PATH] [--out DIR] [--emulator]` |
| `kindle-deploy.sh` | `[--host H] [--port P] [--user U] [--key PATH] [--target T] [--dist DIR] [--skip-backup] [--no-restart] [--emulator]` |
| `kindle-ssh.sh` | `[--emulator] [command ...]`; opens a shell with no command |
| `kindle-scp.sh` | `[--emulator] LOCAL REMOTE_PATH`; `[--emulator] --download REMOTE_PATH LOCAL` |
| `clear-kpp-crash-data.sh` | Install to `/mnt/us/documents`; `[--dry-run]`; see [09.2](09-troubleshooting.md#92-clear-kpp-crash-data) |

### Emulator (`scripts/emulator/`)

`wsl-emulator-setup.sh`, `wsl-emulator-tools.sh`,
`wsl-emulator-qemu-tip.sh`, `import-firmware.sh`, `create-instance.sh`,
`wsl-emu-sdl.sh`, `wsl-emu-check.sh`, `wsl-emu-cli.sh`, `wsl-emu-diag.sh`,
`wsl-emu-deepdiag.sh`, `wsl-emu-kpp.sh`, `wsl-emu-ui.sh`, `wsl-emu-verify.sh`,
`wsl-emu-watchdog.sh`, `run.sh`. See [08-emulator.md](08-emulator.md).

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
| `kppmods` | `897130d` | Fork branch `main` |
| `eink-opkg-beta` | `dc1521b` | `main` |
| `react-kindle` | `158ba72` | `main` |
| `eink-emulator` | `d14ba32` | `main` (optional) |

Update this table when a pin changes.

## 10.6 File map

```text
.env                         local configuration (ignored)
.env.example                 configuration template and documentation
docs/01-prerequisites.md     device/host/account requirements
docs/02-host-setup.md        WSL, clone, dependencies, .env
docs/03-toolchain.md         Bootlin/koxtoolchain, glibc rule
docs/04-device-sdk.md        eink-sdk/opkg bootstrap, backup, offline feed
docs/05-build.md             first build, rebuild, output, IPK note
docs/06-deploy.md            backup, deploy, verify, rollback, return to stock
docs/07-extensions.md        extension catalog and prerequisites
docs/08-emulator.md          optional QEMU loop
docs/09-troubleshooting.md   symptom → fix
docs/10-reference.md         this file
docs/11-development.md       extension development and workbench
knowledge/                   dated engineering log + index
tests/                       offline fixtures
```
