# 2. Host setup

The supported host is **Windows + WSL2 Fedora**. A native Linux host works for
the shell scripts; the PowerShell wrappers are Windows-only.

## 2.1 Install WSL2 and Fedora

Run in an elevated PowerShell:

```powershell
wsl --install -d FedoraLinux-44
wsl -d FedoraLinux-44
```

Inside Fedora, update the base image and verify the repo is visible:

```sh
sudo dnf update -y
ls /mnt/c/Users/<you>/<path>/kindle-modding
```

`WSL_DISTRO` overrides the distro name used by the PowerShell wrappers. The
default is `FedoraLinux-44`.

## 2.2 Install build dependencies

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

## 2.3 Node versions

| Use | Version | Why |
| --- | --- | --- |
| kppmods UI build, browser workbench | Node 24.x | `engines` in `kppmods/package.json` |
| standalone `react-kindle` apps | 16.20.2 | Metro 0.66 breaks on newer Node |

Do not switch the system Node to 16. Keep Node 24 as the default and select 16
only inside the app directory. For example, with `nvm`:

```sh
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash
exec "$SHELL"
nvm install 16.20.2
nvm alias node16 16.20.2
```

```sh
cd MyApp
nvm use 16.20.2
npm run build -- 5.20.0.1
```

Alternatively install Node 16 under `~/node16` and prefix `PATH` per command:

```sh
PATH="$HOME/node16/bin:$PATH" npm run build -- 5.20.0.1
```

## 2.4 Python

Python 3.10+ is enough for the build helpers and tests. The optional lint
environment is pinned by kppmods:

```sh
python3 -m venv .venv
. .venv/bin/activate
pip install -r kppmods/requirements-dev.txt
```

The `.venv/` directory is local and ignored by Git.

## 2.5 Clone the workspace

```sh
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

You should see four commits, one per submodule. A leading `-` means the
submodule is not initialized; a `+` means the working tree is ahead of the
recorded commit.

## 2.6 Native Linux

Install the same packages with your distro's package manager. `dnf` names are
in `scripts/build/wsl-install-deps.sh`; for Debian/Ubuntu the equivalents are
`build-essential cmake ninja-build pkg-config python3 python3-venv
librsvg2-bin rsync curl git`. The shell scripts derive the repository root
from their own location, so no path edits are required.

## 2.7 Next

Install the cross-toolchain: [03-toolchain.md](03-toolchain.md).
