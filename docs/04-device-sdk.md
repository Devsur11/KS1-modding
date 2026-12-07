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

## 4.1 Check what is already installed

```sh
ssh -p 2222 root@<kindle-ip> '
  ls -d /mnt/us/.eink-sdk 2>/dev/null || echo no-sdk
  ls -l /mnt/us/.eink-sdk/control/activate 2>/dev/null
  . /var/local/kindle-opkg/env 2>/dev/null
  command -v opkg; command -v kppmod
'
```

- `no-sdk` → run the bootstrap in 4.2.
- `activate` present but `opkg` missing → the bootstrap was interrupted;
  re-run it.
- `kppmod` missing is normal before the first deploy.

## 4.2 Bootstrap with eink-opkg-beta

The `eink-opkg-beta` submodule contains the installer and the three ABI feeds.
Copy the installer and run it **as root**; it downloads the matching bootstrap
tarball from the public feed.

```sh
scp -O -P 2222 eink-opkg-beta/install.sh root@<kindle-ip>:/tmp/install.sh
ssh -p 2222 root@<kindle-ip> 'sh /tmp/install.sh'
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
access (or a prebuilt offline bundle). The installer downloads with
`/usr/bin/curl`; if it is missing on the device, serve the feed locally or use
an offline bundle instead.

### Offline install

`install.sh --offline DIR` expects `DIR/bundle.tar.gz` and
`DIR/extra-packages.list`. The submodule ships per-ABI bootstrap tarballs, not
a combined offline bundle. If the device has no network, build an offline
bundle on the host from `bootstrap/kindlehf.tar.gz` plus the IPKs you need, or
serve the feed locally and pass its base URL:

```sh
sh /tmp/install.sh http://192.168.100.1:8000
```

## 4.3 Verify the SDK

```sh
ssh -p 2222 root@<kindle-ip> '
  sh /mnt/us/.eink-sdk/control/activate
  . /var/local/kindle-opkg/env
  opkg --version
  opkg list-installed | grep -E "kppmods|dropbear|openssh" || true
  ls -l /var/run/eink-sdk/usr/bin
'
```

`opkg` should now resolve and the feed packages should be visible.

## 4.4 Optional: install the upstream kppmods bundle

The feed contains `kppmods` (`2.0.0+git...`) with a small upstream extension
set. You can install it as a baseline:

```sh
. /var/local/kindle-opkg/env
opkg update
opkg install kppmods
```

The local deploy in [06-deploy.md](06-deploy.md) then replaces it with the
workspace payload, which contains the customised Scribe Toolkit, KPM, browser
and newer extensions. Installing the feed version first is optional; it is a
useful smoke test that opkg works.

## 4.5 Activation and reboots

The runtime is deliberately not persistent in RAM. After every reboot:

```sh
sh /mnt/us/.eink-sdk/control/activate
/var/run/eink-sdk/usr/bin/kppmods-start
```

Or tap **KPP Mods** in the library. The deploy script installs that scriptlet
to `/mnt/us/documents/kppmods.sh`.

Check status:

```sh
. /var/local/kindle-opkg/env
kppmod status
```

## 4.6 If something goes wrong

- **`A unique Kindle or Kobo userstore must be mounted`** — `/mnt/us` is not
  mounted; eject USB file transfer and retry.
- **`USB file transfer is active; eject userstore first`** — same cause; the
  installer holds `/var/run/eink-sdk-userstore.lock`.
- **Download fails** — the device has no DNS/network. Use a local feed or an
  offline bundle.
- **Bootstrap interrupted** — remove `/tmp/eink-opkg-bootstrap.lock` only if
  no installer is running, then re-run `install.sh`.

Before any change, create a backup: [06-deploy.md](06-deploy.md#61-back-up-first).
