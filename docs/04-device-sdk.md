# 4. Device SDK (eink-sdk + opkg)

KPP Mods does not write directly into the stock root filesystem. It lives in a
self-contained SDK store on the Kindle user partition and is linked into
`/var/run` at activation time.

```text
/mnt/us/.eink-sdk/
├─ control/          activate, env, run, package, ssh-server, ...
├─ usr/              SDK binaries and libraries
├─ manifests/        link manifests (applied by eink-sdk-links)
├─ opkg/             opkg.conf, status, lists, cache
└─ var/              runtime state
/var/run/eink-sdk/   active links for the current boot
```

The store survives reboots; the `/var/run` links do not.

Commands in this page use the `.env` connection through
`scripts/device/kindle-ssh.sh` and `kindle-scp.sh`. See
[02-host-setup.md](02-host-setup.md#26-create-and-edit-env).

## 4.1 Back up first

Before installing or changing anything, back up the SDK and the data that the
SDK backup does not cover.

The SDK backup saves `/mnt/us/.eink-sdk` files, `kppmod status`, `kppmod list`
and the installed opkg package list. It does **not** save:

- notebooks under `/mnt/us/.notebooks`
- the catalog databases `/var/local/ksdk.content.db*` and
  `/var/local/ksdk.asset.db*`
- the Carafe `/var/local` flags

Run both backups now:

```sh
# SDK files and package state (safe even before the SDK exists)
bash scripts/device/kindle-backup.sh

# Catalog, notebooks and flags (raw copy; do this before Scribe Toolkit)
bash scripts/device/kindle-ssh.sh '
  set -eu
  dest=/mnt/us/kindle-data
  mkdir -p "$dest"
  cp -a /var/local/ksdk.content.db* "$dest"/ 2>/dev/null || true
  cp -a /var/local/ksdk.asset.db* "$dest"/ 2>/dev/null || true
  cp -a /var/local/ENABLE_KPP_CHROME /var/local/ENABLE_UX_REFRESH /var/local/KINDLE_FEATURE_1479342 "$dest"/ 2>/dev/null || true
  tar czf "$dest/notebooks.tgz" -C /mnt/us .notebooks 2>/dev/null || true
  ls -l "$dest"
'

mkdir -p backups/kindle-data
bash scripts/device/kindle-scp.sh --download /mnt/us/kindle-data/. backups/kindle-data/
```

**Success:** `backups/kindle-backup-*.tgz` exists and `backups/kindle-data/`
contains the copied databases and `notebooks.tgz` when those files exist.

## 4.2 Check what is already installed

```sh
bash scripts/device/kindle-ssh.sh '
  ls -d /mnt/us/.eink-sdk 2>/dev/null || echo no-sdk
  ls -l /mnt/us/.eink-sdk/control/activate 2>/dev/null
  . /var/local/kindle-opkg/env 2>/dev/null
  command -v opkg; command -v kppmod
'
```

- `no-sdk` → run the bootstrap in 4.3.
- `activate` present but `opkg` missing → the bootstrap was interrupted;
  re-run it.
- `kppmod` missing is normal before the first deploy.

## 4.3 Bootstrap with eink-opkg-beta

The `eink-opkg-beta` submodule contains the installer and the three ABI feeds.
Copy the installer and run it **as root**; it downloads the matching bootstrap
tarball from the public feed.

```sh
bash scripts/device/kindle-scp.sh eink-opkg-beta/install.sh /tmp/install.sh
bash scripts/device/kindle-ssh.sh 'sh /tmp/install.sh'
```

What it does:

1. Reads the ARM ABI from `/bin/sh` and selects `kindlehf` (hard-float).
2. Downloads `https://katadelos.github.io/eink-opkg-beta/bootstrap/kindlehf.tar.gz`.
3. Extracts the seed `opkg`, control scripts and `eink-sdk-links` into
   `/mnt/us/.eink-sdk`.
4. Runs `control/activate`, seeds the packages, writes
   `/mnt/us/.eink-sdk/opkg/opkg.conf`, and runs `opkg update`.
5. Prints `Ready.` and the post-boot activation command.

Requirements: root, a writable `/mnt/us`, an executable tmpfs, and network
access (or one of the alternatives in 4.6). The installer downloads with
`/usr/bin/curl`; if it is missing on the device, use a local feed or an offline
bundle.

## 4.4 Verify the SDK

```sh
bash scripts/device/kindle-ssh.sh '
  sh /mnt/us/.eink-sdk/control/activate
  . /var/local/kindle-opkg/env
  opkg --version
  opkg list-installed | grep -E "kppmods|dropbear|openssh" || true
  ls -l /var/run/eink-sdk/usr/bin
'
```

**Success:** `opkg --version` prints a version, `/mnt/us/.eink-sdk/control/activate`
exists, and the feed packages are listed.

`kppmod` and `kppmods-start` may still be missing here. They are installed by
the build/deploy step, not by the SDK bootstrap. Continue with
[05-build.md](05-build.md) and [06-deploy.md](06-deploy.md); activation after a
reboot is covered in [06.6](06-deploy.md#66-after-a-reboot).

## 4.5 Optional: install the upstream kppmods bundle

**Optional, skip on first install.** The feed contains `kppmods`
(`2.0.0+git...`) with a small upstream extension set. You can install it as a
baseline and a smoke test:

```sh
bash scripts/device/kindle-ssh.sh '. /var/local/kindle-opkg/env; opkg update; opkg install kppmods'
```

The local deploy in [06-deploy.md](06-deploy.md) then replaces it with the
workspace payload, which contains the customised Scribe Toolkit, KPM, browser
and newer extensions. You do not need this package for the normal path.

## 4.6 Optional: offline bundle and local feed

**Optional, only if the device cannot reach the public feed.** These are two
different fallbacks; use one, not both.

### Offline bundle (no network)

`install.sh --offline DIR` reads everything from a local directory and makes no
network requests. `DIR` must contain:

- `bundle.tar.gz` — the per-ABI bootstrap tarball renamed
- `extra-packages.list` — packages to install from `DIR`

```sh
# on the host, build DIR from bootstrap/kindlehf.tar.gz + the IPKs you need
mkdir -p /tmp/install-offline
cp eink-opkg-beta/bootstrap/kindlehf.tar.gz /tmp/install-offline/bundle.tar.gz
# extra-packages.list: one IPK filename per line; copy those IPKs there too
bash scripts/device/kindle-scp.sh /tmp/install-offline /tmp/install-offline
bash scripts/device/kindle-ssh.sh 'sh /tmp/install.sh --offline /tmp/install-offline'
```

The `eink-opkg-beta` submodule ships per-ABI bootstrap tarballs, not a combined
offline bundle. Build the bundle from `bootstrap/kindlehf.tar.gz` plus the IPKs
you need.

### Local network feed (device still needs LAN access)

This is **not** offline: the device downloads from a local HTTP server instead
of GitHub. Pass the feed base URL to the installer:

```sh
# on a host reachable from the Kindle
cd eink-opkg-beta
python3 -m http.server 8000

# on the device
sh /tmp/install.sh http://192.168.1.10:8000
```

## 4.7 If something goes wrong

- **`A unique Kindle or Kobo userstore must be mounted`** — `/mnt/us` is not
  mounted; eject USB file transfer and retry.
- **`USB file transfer is active; eject userstore first`** — same cause; the
  installer holds `/var/run/eink-sdk-userstore.lock`.
- **Download fails** — the device has no DNS/network. Use a local feed or an
  offline bundle from 4.6.
- **Bootstrap interrupted** — remove `/tmp/eink-opkg-bootstrap.lock` only if
  no installer is running, then re-run `install.sh`.

Before any change, keep the backups from 4.1 current.
