# Kindle Scribe 1 modding workspace

A reproducible workspace for turning a Kindle Scribe (1st generation, firmware
5.20.3) into a fully customised **KPP Mods** device: Scribe Toolkit (Carafe
navigation, Home Quick notes, Workspace folders, stylus keyboard and the 2026
feature toggles), Kindle Package Manager, unlocked browser downloads, EPUB
reader, Home cleanup, quick settings and the build/deploy/backup tooling that
keeps all of it working.

Everything needed after the device is ready is pinned here: upstream projects
are git submodules, the build is scripted, and `docs/` explains each step in
order instead of skipping straight to a deploy command.

> **Warning:** Modding a Kindle can brick it, wipe data, break the stock UI or
> interfere with updates. Back up first and keep a recovery path. This project
> is provided as-is under the MIT license, without warranty; you are responsible
> for your device. Only firmware 5.20.3 is supported.

## Quick start

Complete [docs/01-prerequisites.md](docs/01-prerequisites.md) first, then run
this path from WSL. Each step links to the full explanation and success check.

```sh
# 1. clone inside WSL
git clone https://github.com/Devsur11/KS1-modding.git kindle-modding
cd kindle-modding
git submodule update --init kppmods eink-opkg-beta react-kindle

# 2. create the local configuration and edit KINDLE_HOST / KINDLE_PORT
cp .env.example .env

# 3. toolchain
bash scripts/build/wsl-fetch-bootlin.sh
bash scripts/build/wsl-wire-bootlin.sh

# 4. device SDK (installs opkg/eink-sdk, not KPP Mods itself)
bash scripts/device/kindle-scp.sh eink-opkg-beta/install.sh /tmp/install.sh
bash scripts/device/kindle-ssh.sh 'sh /tmp/install.sh'

# 5. backup the SDK (catalog/notebooks: docs/06-deploy.md)
bash scripts/device/kindle-backup.sh

# 6. build the payload
bash scripts/build/build-kindlehf.sh --sync-from-windows --clean

# 7. deploy
bash scripts/device/kindle-deploy.sh

# 8. enable the main extension
bash scripts/device/kindle-ssh.sh '. /var/local/kindle-opkg/env; kppmod enable scribe-toolkit'
```

On Windows, steps 6–7 are:

```powershell
.\scripts\windows\Build-Kindlehf.ps1 -SyncFromWindows -Clean
.\scripts\windows\Kindle-Deploy.ps1
```

**Success:** Settings → Mods → Scribe Toolkit opens and lists its toggles.
Open [docs/02-host-setup.md](docs/02-host-setup.md) for the host setup,
[docs/04-device-sdk.md](docs/04-device-sdk.md) for the SDK, and
[docs/06-deploy.md](docs/06-deploy.md) for backup/rollback details.

## Documentation

Read in order. Every page is written so a fresh machine can follow it.

| Step | Document | What it covers |
| --- | --- | --- |
| 1 | [docs/01-prerequisites.md](docs/01-prerequisites.md) | Device, host and account requirements |
| 2 | [docs/02-host-setup.md](docs/02-host-setup.md) | Windows + WSL Fedora (or Linux), Node, Python, `.env` |
| 3 | [docs/03-toolchain.md](docs/03-toolchain.md) | ARM hard-float toolchain and the glibc ceiling |
| 4 | [docs/04-device-sdk.md](docs/04-device-sdk.md) | eink-sdk/opkg on the Kindle |
| 5 | [docs/05-build.md](docs/05-build.md) | Building the kindlehf payload |
| 6 | [docs/06-deploy.md](docs/06-deploy.md) | Backup, deploy, activate and verify |
| 7 | [docs/07-extensions.md](docs/07-extensions.md) | Every extension and its prerequisites |
| 8 | [docs/08-emulator.md](docs/08-emulator.md) | Optional emulator loop |
| 9 | [docs/09-troubleshooting.md](docs/09-troubleshooting.md) | Symptom → cause → fix |
| 10 | [docs/10-reference.md](docs/10-reference.md) | Paths, `.env` variables, script index |
| 11 | [docs/11-development.md](docs/11-development.md) | Adding an extension and the browser workbench |

`knowledge/` is the engineering log: dated notes with evidence, failed
approaches and verified fixes. Read the relevant note before re-investigating
a problem.

## Repository layout

```text
kindle-modding/
├─ README.md                  ← you are here
├─ AGENTS.md                  agent/operator rules (read before changing anything)
├─ docs/                      step-by-step documentation
├─ scripts/
│  ├─ windows/                PowerShell entry points (call WSL)
│  ├─ build/                  host setup, toolchains, cross-build
│  ├─ device/                 backup, deploy, device cleanup
│  ├─ emulator/               optional QEMU loop
│  ├─ tools/                  screenshot conversion, kindletool wrapper
│  └─ lib/kindle-env.sh       shared paths + SSH/toolchain helpers
├─ tests/                     offline fixtures
├─ knowledge/                 dated engineering notes
├─ vendor/                    packed react-kindle tarball
├─ .env.example               configuration template (copy to .env)
├─ kppmods/                   submodule: framework, extensions, build
├─ eink-opkg-beta/            submodule: opkg bootstrap + package feeds
├─ react-kindle/              submodule: component toolkit
└─ eink-emulator/             submodule: emulator (optional)
```

`backups/`, `.venv/`, `node_modules/`, `.cache/` and `out/` are local only.

## Submodules

| Path | Upstream | Why it is pinned |
| --- | --- | --- |
| `kppmods/` | `Devsur11/kppmods` branch `main` | Carries the Scribe Toolkit, KPM, browser and Carafe work that is not upstream |
| `eink-opkg-beta/` | `katadelos/eink-opkg-beta` | Device-side opkg + eink-sdk bootstrap and the `kindlehf` feed |
| `react-kindle/` | `katadelos/react-kindle` | UI toolkit and `react-kindle-0.1.0.tgz` source |
| `eink-emulator/` | `katadelos/eink-emulator` | Optional emulator; the WSL runner is a separate clone |

The `kppmods` pin lives on the `Devsur11/kppmods` fork, not upstream. Verify it
is fetchable before cloning the parent:

```sh
git ls-remote https://github.com/Devsur11/kppmods refs/heads/main
# 897130d...  refs/heads/main
```

Clone only what you need:

```sh
git clone https://github.com/Devsur11/KS1-modding.git kindle-modding
cd kindle-modding
git submodule update --init kppmods eink-opkg-beta react-kindle
```

Do **not** use `--recursive`: the emulator submodule has its own QEMU
submodule that needs the runner-specific commit (see
[docs/08-emulator.md](docs/08-emulator.md)). Initialize `eink-emulator` only
when you actually need it.

Then create the local configuration:

```sh
cp .env.example .env
# edit KINDLE_HOST, KINDLE_PORT, KINDLE_USER, KINDLE_KEY and WSL_DISTRO
```

`.env` is ignored by Git; `.env.example` documents every value. See
[docs/02-host-setup.md](docs/02-host-setup.md#26-create-and-edit-env) and the
full table in [docs/10-reference.md](docs/10-reference.md#102-environment-variables).

## Quick reference

| Task | Command |
| --- | --- |
| Install host dependencies (WSL Fedora) | `bash scripts/build/wsl-install-deps.sh` |
| Install the Bootlin toolchain | `bash scripts/build/wsl-fetch-bootlin.sh && bash scripts/build/wsl-wire-bootlin.sh` |
| Build kindlehf (WSL) | `bash scripts/build/build-kindlehf.sh --target kindlehf --sync-from-windows` |
| Build kindlehf (Windows) | `.\scripts\windows\Build-Kindlehf.ps1 -SyncFromWindows` |
| Back up the device | `.\scripts\windows\Kindle-Backup.ps1` |
| Deploy (auto-backup) | `.\scripts\windows\Kindle-Deploy.ps1` |
| Device shell | `bash scripts/device/kindle-ssh.sh` |
| Device status | `bash scripts/device/kindle-ssh.sh '. /var/local/kindle-opkg/env; kppmod status'` |
| Re-activate after reboot | `bash scripts/device/kindle-ssh.sh 'sh /mnt/us/.eink-sdk/control/activate && /var/run/eink-sdk/usr/bin/kppmods-start'` |
| Run the emulator | `.\scripts\windows\Emu-Graphical.ps1` |

## What this repository deliberately does not contain

- Device provisioning that happens before this workspace (see
  [docs/01-prerequisites.md](docs/01-prerequisites.md)).
- The private eink-sdk used for host-side IPK packaging. Direct-copy deploy
  does not need it; `docs/05-build.md` explains the difference.
- Firmware images, device backups or account credentials.

## License

MIT for this repository's original code; see [LICENSE](LICENSE). Submodules and
the packed `react-kindle` tarball keep their upstream licenses; see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
