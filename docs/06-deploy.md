# 6. Deploy

Deployment copies the built payload into the device SDK store, regenerates the
link manifest and activates the runtime. It does **not** use opkg, so it works
without the private host SDK.

## 6.1 Back up first

`kindle-deploy.sh` backs up automatically unless `--skip-backup` is passed, but
you can take an explicit backup at any time:

```powershell
.\scripts\windows\Kindle-Backup.ps1
```

```sh
bash scripts/device/kindle-backup.sh
```

The backup captures `/mnt/us/.eink-sdk` files, `kppmod status`, `kppmod list`
and the installed opkg package list into `backups/kindle-backup-<ts>.tgz`
plus text logs. It never touches the stock root filesystem.

## 6.2 Preflight

```sh
# On the host: the payload exists (DIST_HF comes from .env)
. scripts/lib/kindle-env.sh
test -f "$DIST_HF/usr/bin/kppmod" && echo payload-ok

# On the device: the SDK store exists (see 04-device-sdk.md)
bash scripts/device/kindle-ssh.sh 'ls -d /mnt/us/.eink-sdk && echo sdk-ok'
```

The deploy script aborts if `/mnt/us/.eink-sdk` is missing. That is intentional:
the SDK owns `control/activate` and `usr/libexec/eink-sdk-links`.

## 6.3 Deploy

**Windows:**

```powershell
.\scripts\windows\Kindle-Deploy.ps1
.\scripts\windows\Kindle-Deploy.ps1 -SkipBackup
.\scripts\windows\Kindle-Deploy.ps1 -Target kindlepw2
```

**WSL/Linux:**

```sh
bash scripts/device/kindle-deploy.sh
bash scripts/device/kindle-deploy.sh --target kindlehf --no-restart
```

Flags:

| Flag | Effect |
| --- | --- |
| `--host H` / `--port P` / `--user U` / `--key PATH` | Override the `.env` connection |
| `--emulator` | Use the `EMU_*` connection from `.env` |
| `--target kindlehf\|kindlepw2` | Select `DIST_HF` / `DIST_PW2` |
| `--dist DIR` | Use a payload directory other than `DIST_HF`/`DIST_PW2` |
| `--skip-backup` | Do not create a PC-side backup first |
| `--no-restart` | Install files/links but skip activation and reload |

Connection defaults come from `.env` (`KINDLE_HOST`, `KINDLE_PORT`,
`KINDLE_USER`, `KINDLE_KEY`). See
[02-host-setup.md](02-host-setup.md#26-create-and-edit-env).

## 6.4 What deploy does

1. Verifies `DIST/usr/bin/kppmod` exists.
2. Tests SSH and confirms `/mnt/us/.eink-sdk` is present.
3. Runs the backup (unless skipped).
4. Uploads `DIST/usr` to `/tmp/kppmods-new`.
5. Copies the current files to `/mnt/us/.eink-sdk-backup-<ts>` on the device.
6. Removes the old `manifests/kppmods.links` with `eink-sdk-links remove`.
7. Installs `usr/bin/kppmod`, `usr/bin/kppmods-start`, `usr/lib/kppmods` and
   `usr/share/kppmods`.
8. Regenerates `manifests/kppmods.links` so activation exposes the new files.
9. Copies the library scriptlet to `/mnt/us/documents/kppmods.sh`.
10. Runs `control/activate` and `kppmods-start`, then prints the linked paths.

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

Expect every installed extension to appear and the native diagnostics to show
zero errors. Then open the contributed screen and confirm it renders; a clean
status is not visual proof.

Screenshots can be inspected without writing to the device; see the note in
`knowledge/` for the current framebuffer method.

## 6.6 After a reboot

The runtime is gone from RAM by design:

```sh
bash scripts/device/kindle-ssh.sh 'sh /mnt/us/.eink-sdk/control/activate && /var/run/eink-sdk/usr/bin/kppmods-start'
```

Or tap **KPP Mods** in the library. Do not redeploy to "restore" the UI; the
payload is still on `/mnt/us`.

## 6.7 Rollback

Two levels:

1. **Device-side copy** made by the deploy script:
   `/mnt/us/.eink-sdk-backup-<ts>/`. Copy the files back and re-activate.
2. **PC-side tarball** in `backups/`:
   unpack the paths into the same locations under `/mnt/us/.eink-sdk`, then
   run `activate` + `kppmods-start`.

There is no opkg transaction rollback in this workflow; the backup is the
rollback.

## 6.8 Device layout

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

## 6.9 Warnings

- Deploy the payload you just built. An old `dist` can contain deleted
  extensions (for example `workplace-tab`, which froze KPP when pressed).
- Do not copy `usr/` by hand and skip the manifest; the runtime will not see
  the files.
- Native extensions must match the firmware build. If the device is not on the
  expected 5.20.x build, some modules will refuse to load; check
  `kppmod status`.
