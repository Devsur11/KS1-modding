# 6. Deploy

Deployment copies the built payload into the device SDK store, regenerates the
link manifest and activates the runtime. It does **not** use opkg, so it works
without the private host SDK.

## Before you start

- Firmware **5.20.3 only**. Native extensions target that build; do not deploy
  to 5.20.0.1, 5.20.1 or a 5.20.x variant.
- A finished `kindlehf` payload from [05-build.md](05-build.md).
- The SDK store exists from [04-device-sdk.md](04-device-sdk.md).
- Current backups from 6.1.

If any of these is missing, stop and fix it first.

## 6.1 Back up first

`kindle-deploy.sh` backs up automatically unless `--skip-backup` is passed, but
take an explicit backup before changing anything:

```powershell
.\scripts\windows\Kindle-Backup.ps1
```

```sh
bash scripts/device/kindle-backup.sh
```

The SDK backup saves `/mnt/us/.eink-sdk` files, the KPP manifest, `kppmod
status`, `kppmod list` and the installed opkg package list into
`backups/kindle-backup-<ts>.tgz` plus text logs. It never touches the stock
root filesystem.

It does **not** cover notebook files, the catalog databases or the Carafe
flags. Copy those before enabling Scribe Toolkit or notebook migration:

```sh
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

**Success:** a new `backups/kindle-backup-*.tgz` exists, and
`backups/kindle-data/` holds the copied databases/flags plus `notebooks.tgz`
when those files exist.

## 6.2 Preflight

Run these from the repository root.

```sh
# On the host: the payload exists (DIST_HF comes from .env)
. scripts/lib/kindle-env.sh
test -f "$DIST_HF/usr/bin/kppmod" && echo payload-ok

# On the device: the SDK store exists (see 04-device-sdk.md)
bash scripts/device/kindle-ssh.sh 'ls -d /mnt/us/.eink-sdk && echo sdk-ok'
```

The deploy script aborts if `/mnt/us/.eink-sdk` is missing. That is intentional:
the SDK owns `control/activate` and `usr/libexec/eink-sdk-links`.

**Success:** both commands print `payload-ok` and `sdk-ok`.

## 6.3 Deploy

The normal deploy is a single command.

**Windows:**

```powershell
.\scripts\windows\Kindle-Deploy.ps1
```

**WSL/Linux:**

```sh
bash scripts/device/kindle-deploy.sh
```

Useful variants (all optional):

| Variant | Effect |
| --- | --- |
| `.\scripts\windows\Kindle-Deploy.ps1 -SkipBackup` or `kindle-deploy.sh --skip-backup` | Skip the automatic backup |
| `--no-restart` | Install files/links but do not activate or reload |
| `--emulator` | Use the `EMU_*` connection from `.env` |
| `--host H` / `--port P` / `--user U` / `--key PATH` | Override the `.env` connection for one run |
| `--target kindlepw2` | **Other Kindles only**; not for the Scribe |

Connection defaults come from `.env` (`KINDLE_HOST`, `KINDLE_PORT`,
`KINDLE_USER`, `KINDLE_KEY`). See
[02-host-setup.md](02-host-setup.md#26-create-and-edit-env).

**Success:** the command ends with the linked `kppmod` paths and no SSH/tar
error.

## 6.4 What deploy does

1. Verifies `DIST/usr/bin/kppmod` exists.
2. Tests SSH and confirms `/mnt/us/.eink-sdk` is present.
3. Runs the backup (unless skipped).
4. Uploads `DIST/usr` to `/tmp/kppmods-new`.
5. Copies the current files to `/mnt/us/.eink-sdk-backup-<ts>` on the device.
6. Removes the old `manifests/kppmods.links` with `eink-sdk-links remove`.
7. Installs `usr/bin/kppmod`, `usr/bin/kppmods-start`, `usr/lib/kppmods` and
   `usr/share/kppmods`.
8. On the first deploy, writes the fresh-install extension set: App Launcher,
   Scribe Toolkit, Kindle Package Manager, Kindle Tools and Browser Unlocked
   are enabled; everything else starts disabled. Later deploys keep the saved
   set. Remove `/mnt/us/.eink-sdk/var/lib/kppmods/disabled.json` before
   deploying to apply the fresh-install set again.
9. Regenerates `manifests/kppmods.links` so activation exposes the new files.
10. Copies the library scriptlet to `/mnt/us/documents/kppmods.sh`.
11. Runs `control/activate` and `kppmods-start`, then prints the linked paths.

The manifest step matters: the SDK only links what the manifest describes.
Files copied by hand without a manifest are invisible after activation.

## 6.5 Verify

```sh
bash scripts/device/kindle-ssh.sh '
  . /var/local/kindle-opkg/env
  kppmod status
  kppmod list
'
```

Expect every installed extension and zero native errors. Open
**Settings → Extensions** to see the fresh-install set: App Launcher, Scribe
Toolkit, Kindle Package Manager, Kindle Tools and Browser Unlocked are on; the
rest are off.

Then open **Settings → Mods → Scribe Toolkit**. The page should list the toolkit toggles
(Carafe navigation, Home Quick notes, Workspace folders, Stylus keyboard and
the opt-in 2026 features). If the entry is missing, check `kppmod status` and
the runtime log before changing anything.

A clean status is not visual proof; open the screen. Framebuffer capture notes
are in
[knowledge/2026-11-11-hide-kindle-plus.md](../knowledge/2026-11-11-hide-kindle-plus.md).

**Success:** the toolkit page opens and the toggles render.

## 6.6 After a reboot

The runtime is gone from RAM by design:

```sh
bash scripts/device/kindle-ssh.sh 'sh /mnt/us/.eink-sdk/control/activate && /var/run/eink-sdk/usr/bin/kppmods-start'
```

Or tap **KPP Mods** in the library. Do not redeploy to "restore" the UI; the
payload is still on `/mnt/us`.

## 6.7 Rollback to a previous mod install

There is no opkg transaction rollback. A first deploy has no previous install;
use 6.8 instead.

First list the device-side backup the deploy created:

```sh
bash scripts/device/kindle-ssh.sh 'ls -d /mnt/us/.eink-sdk-backup-*'
```

Replace `<ts>` in the following with that directory's timestamp:

```sh
bash scripts/device/kindle-ssh.sh '
  set -eu
  BK=/mnt/us/.eink-sdk-backup-<ts>
  cp -a "$BK/usr_bin_kppmod.bak" /mnt/us/.eink-sdk/usr/bin/kppmod
  cp -a "$BK/usr_bin_kppmods-start.bak" /mnt/us/.eink-sdk/usr/bin/kppmods-start
  rm -rf /mnt/us/.eink-sdk/usr/lib/kppmods /mnt/us/.eink-sdk/usr/share/kppmods
  cp -a "$BK/usr_lib_kppmods.bak" /mnt/us/.eink-sdk/usr/lib/kppmods
  cp -a "$BK/usr_share_kppmods.bak" /mnt/us/.eink-sdk/usr/share/kppmods
  cp -a "$BK/manifests_kppmods.links.bak" /mnt/us/.eink-sdk/manifests/kppmods.links
  sh /mnt/us/.eink-sdk/control/activate
  /var/run/eink-sdk/usr/bin/kppmods-start
'
```

If the restored tree does not match the current manifest (for example you
removed or added extensions), redeploy the matching older build instead; deploy
regenerates the manifest. Backups made before the manifest was added to the
backup do not contain `manifests_kppmods.links.bak`.

The PC-side tarball can also be restored:

```sh
bash scripts/device/kindle-scp.sh backups/kindle-backup-<ts>.tgz /tmp/restore.tgz
bash scripts/device/kindle-ssh.sh '
  tar xzf /tmp/restore.tgz -C /
  sh /mnt/us/.eink-sdk/control/activate
  /var/run/eink-sdk/usr/bin/kppmods-start
'
```

The tarball includes the payload and manifest; the separate `kindle-data`
backup is not part of it.

**Success:** after activation, `kppmod status` matches the older install and
the UI opens.

## 6.8 Return to stock

Use this when something is broken and there is no earlier mod install to
restore.

1. **Disable the extensions.** Open **Settings → Extensions**, turn off the
   custom entries and press **Apply**. From the host you can do the same for
   the common extensions:

   ```sh
   for id in scribe-toolkit browser-downloads kindle-package-manager quick-tools; do
     bash scripts/device/kindle-ssh.sh ". /var/local/kindle-opkg/env; kppmod disable $id"
   done
   ```

   Use `kppmod list` first if your install has other custom IDs.

2. **Remove the three Carafe flags.** The extension script does it, or remove
   the files directly:

   ```sh
   bash scripts/device/kindle-ssh.sh 'sh /mnt/us/.eink-sdk/usr/lib/kppmods/extensions/scribe-toolkit/scripts/navigation.sh clear'

   # fallback if the extension files are already gone
   bash scripts/device/kindle-ssh.sh 'rm -f /var/local/ENABLE_KPP_CHROME /var/local/ENABLE_UX_REFRESH /var/local/KINDLE_FEATURE_1479342'
   ```

   This repository does not ship a separate "Clear nav flags" scriptlet;
   `navigation.sh clear` is the shipped equivalent.

3. **Reboot** so KPP starts without the flags:

   ```sh
   bash scripts/device/kindle-ssh.sh 'sync; reboot'
   ```

**Success:** after the reboot the stock interface starts without the Carafe
layout or the KPP Mods tabs.

To remove KPP entirely (optional, after the backups):

```sh
bash scripts/device/kindle-ssh.sh 'rm -rf /mnt/us/.eink-sdk /mnt/us/documents/kppmods.sh'
```

That deletes the SDK store, settings and scriptlet; keep the PC backups.

## 6.9 Device layout

| Path | Contents |
| --- | --- |
| `/mnt/us/.eink-sdk/usr/bin/kppmod` | Runtime CLI |
| `/mnt/us/.eink-sdk/usr/bin/kppmods-start` | Background starter |
| `/mnt/us/.eink-sdk/usr/lib/kppmods/` | Host libraries and extensions |
| `/mnt/us/.eink-sdk/usr/share/kppmods/` | Upstart units, scriptlet, mount helper |
| `/mnt/us/.eink-sdk/manifests/kppmods.links` | Link manifest |
| `/mnt/us/.eink-sdk/var/lib/kppmods/` | Settings and runtime state |
| `/var/run/eink-sdk/` | Active links for the current boot |
| `/mnt/us/documents/kppmods.sh` | Library scriptlet |

## 6.10 Warnings

- Deploy the payload you just built. An old `dist` can contain extensions that
  were removed from the current source.
- Do not copy `usr/` by hand and skip the manifest; the runtime will not see
  the files.
