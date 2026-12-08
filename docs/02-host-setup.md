# 2. Host setup

The supported host is **Windows + WSL2 Fedora**. A native Linux host works for
the shell scripts; the PowerShell wrappers are Windows-only.

## 2.1 Install WSL2 and Fedora

Run in an elevated PowerShell:

```powershell
wsl --install -d FedoraLinux-44
wsl -d FedoraLinux-44
```

Inside Fedora, update the base image:

```sh
sudo dnf update -y
```

`WSL_DISTRO` in `.env` selects the distro used by the PowerShell wrappers.
The recommended sample is `FedoraLinux-44`, which matches
`scripts/build/wsl-install-deps.sh`; set the name you installed.

**Success:** `wsl -d FedoraLinux-44` opens a Fedora shell.

## 2.2 Clone the workspace inside WSL

Do the clone and all later Git operations **inside WSL**, not in PowerShell. A
Windows checkout can introduce CRLF line endings and break the shell scripts.

```sh
sudo dnf install -y git
git clone https://github.com/Devsur11/KS1-modding.git kindle-modding
cd kindle-modding
git submodule update --init kppmods eink-opkg-beta react-kindle
```

Add the emulator only when needed:

```sh
git submodule update --init eink-emulator
```

Never use `--recursive`: the emulator's QEMU submodule requires a
runner-specific commit (see [08-emulator.md](08-emulator.md)).

Confirm the pins:

```sh
git submodule status
```

You should see four entries. A leading `-` on `eink-emulator` is normal when
you skipped the optional emulator. A `+` means a submodule working tree differs
from the recorded commit.

**Success:** the repository is at
`/mnt/c/Users/<you>/<path>/kindle-modding` and `git submodule status` lists the
three required submodules without `+`.

## 2.3 Install build dependencies

From the repository root, inside WSL:

```sh
cd /mnt/c/Users/<you>/<path>/kindle-modding
bash scripts/build/wsl-install-deps.sh
```

That script installs Git, CMake, GCC/G++, Python, tar/zip, OpenSSH, rsync,
`rsvg-convert`, koxtoolchain prerequisites and Node 24. Review it before
running; it uses `sudo dnf`.

Then confirm:

```sh
cmake --version | head -1     # 3.25 or newer
node --version                # v24.x
python3 --version
git --version
rsvg-convert --version
```

**Success:** all five commands print a version.

## 2.4 Node versions (Node 16 is optional)

| Use | Version | Why |
| --- | --- | --- |
| kppmods UI build, browser workbench | Node 24.x | `engines` in `kppmods/package.json` |
| standalone `react-kindle` apps | 16.20.2 | Metro 0.66 breaks on newer Node |

**Optional, skip on first install:** install Node 16 only if you build
standalone `react-kindle` apps. Do not switch the system Node to 16. Keep Node
24 as the default and select 16 only inside the app directory. For example,
with `nvm`:

```sh
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash
exec "$SHELL"
nvm install 16.20.2
nvm alias node16 16.20.2
```

```sh
cd MyApp
nvm use 16.20.2
npm run build -- 5.20.3
```

Alternatively install Node 16 under `~/node16` and prefix `PATH` per command:

```sh
PATH="$HOME/node16/bin:$PATH" npm run build -- 5.20.3
```

**Success (optional):** `node --version` is `v16.20.2` inside `MyApp`.

## 2.5 Python (linting is optional)

Python 3.10+ is needed by the build helpers. The lint environment is optional:

```sh
python3 -m venv .venv
. .venv/bin/activate
pip install -r kppmods/requirements-dev.txt
```

The `.venv/` directory is local and ignored by Git.

**Success:** `python3 --version` is 3.10 or newer. The lint environment is not
required for a build.

## 2.6 Create and edit `.env`

All device and host settings live in one local file. Copy the committed
template and edit it:

```sh
cp .env.example .env
```

`.env` is ignored by Git. `.env.example` documents every value; the full
reference is in [10-reference.md](10-reference.md#102-environment-variables).

The minimum you normally change:

| Variable | Example | Meaning |
| --- | --- | --- |
| `KINDLE_HOST` | `192.168.1.50` | Kindle address (no scheme) |
| `KINDLE_PORT` | `22` or `2222` | SSH port |
| `KINDLE_USER` | `root` | SSH user |
| `KINDLE_KEY` | `~/.ssh/id_ed25519` | Private key |
| `WSL_DISTRO` | `FedoraLinux-44` | Distro used by the PowerShell wrappers (recommended) |

Example `.env`:

```dotenv
KINDLE_HOST=192.168.1.50
KINDLE_PORT=22
KINDLE_USER=root
KINDLE_KEY=~/.ssh/id_ed25519
WSL_DISTRO=FedoraLinux-44
```

If your SSH access comes from USBnet or KOReader's SSH server, set
`KINDLE_PORT=2222`; stock/ordinary SSH uses 22. Set it to whichever port your
SSH server actually listens on (see [07-extensions.md](07-extensions.md#77-quick-tools)).

`FedoraLinux-44` is the recommended sample and matches the dependency script;
set the distro you actually installed. For Debian/Ubuntu, adapt the package
list in `scripts/build/wsl-install-deps.sh`.

Rules:

- One `KEY=VALUE` per line; use full-line `#` comments, not inline comments.
- Paths are WSL paths: `/home/...`, `/mnt/c/...`, or `~/...`.
- Quote values that contain spaces.
- `.env` wins over ambient environment variables; command-line flags win over
  `.env` for one run.
- Windows-created CRLF files are converted while loading, so a `.env` saved by
  a Windows editor works.

On Windows, `KINDLE_KEY` is a WSL path. If the key only exists on the Windows
side, set `WIN_SSH_KEY=/mnt/c/Users/<you>/.ssh/<key>`; it is copied to `~/.ssh`
with mode 600 on first use.

**Success:** `.env` has a real `KINDLE_HOST` and `WSL_DISTRO`, and the key path
points at an existing key (or `WIN_SSH_KEY` does).

## 2.7 Verify the device connection

This only reads `uname`; it does not change anything on the device.

```sh
bash scripts/device/kindle-ssh.sh 'uname -a'
```

**Success:** the output shows an ARMv7 hard-float kernel and the device answers
without a password prompt. If `KINDLE_HOST` is empty, the script tells you to
edit `.env`.

## 2.8 Native Linux

Install the same packages with your distro's package manager. `dnf` names are
in `scripts/build/wsl-install-deps.sh`; for Debian/Ubuntu the equivalents are
`build-essential cmake ninja-build pkg-config python3 python3-venv
librsvg2-bin rsync curl git`. The shell scripts derive the repository root
from their own location, so no path edits are required.

## 2.9 Next

Install the cross-toolchain: [03-toolchain.md](03-toolchain.md).
