# 9. Troubleshooting

Check `kppmod status`, the device log, and the relevant note in `knowledge/`
before changing anything. The first section covers failures that make the UI
unusable; the rest are ordinary build/runtime issues.

## 9.1 UI and data emergencies

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| UI stuck, blank, or crash-looping | Bad extension/native, stale payload, corrupted settings, or the runtime did not start | If SSH works: `kppmod status`, then `kppmod disable <id>` for the last change. If SSH is dead: reboot, re-run `activate` + `kppmods-start`, or restore the previous install from [06.7](06-deploy.md#67-rollback-to-a-previous-mod-install). If there is no usable install, use [06.8](06-deploy.md#68-return-to-stock). |
| A book crashes the UI when opened | The document is corrupt, or a reader extension (`epub`, a reader native) is failing | Move the book out of `/mnt/us/documents` and reopen. If the crash follows the book, it is the document. If it follows the reader, disable that extension (`kppmod disable epub` if installed), re-activate, and capture `/var/log/messages`. |
| New navigation still shows in stock UI | Carafe flags remain in `/var/local`, or `quickstepd` cached the old value | Settings → Mods → Scribe Toolkit → turn **Carafe navigation** off and Apply. Or run `navigation.sh clear`, remove the three flags, and reboot (see below). |
| Notebooks missing after switching | Notebook migration was enabled, or the catalog backend moved between `ksdk.content.db` and `ksdk.asset.db` | Check `/mnt/us/.notebooks` first. Restore `ksdk.content.db*` and `ksdk.asset.db*` from the [06.1](06-deploy.md#61-back-up-first) backup, reboot, and do not re-enable notebook migration. See [the notebook storage note](../knowledge/2026-12-07-scribe-notebook-db.md). |

### Recovering a blank UI over SSH

```sh
# Is the device reachable?
bash scripts/device/kindle-ssh.sh 'uname -a'

# What is loaded?
bash scripts/device/kindle-ssh.sh '. /var/local/kindle-opkg/env; kppmod status; kppmod list'

# Disable the last change (replace the id)
bash scripts/device/kindle-ssh.sh '. /var/local/kindle-opkg/env; kppmod disable <id>'
```

If the runtime is not answering, re-activate and start it:

```sh
bash scripts/device/kindle-ssh.sh 'sh /mnt/us/.eink-sdk/control/activate && /var/run/eink-sdk/usr/bin/kppmods-start'
```

If that does not recover the UI, restore the previous install
([06.7](06-deploy.md#67-rollback-to-a-previous-mod-install)) or return to stock
([06.8](06-deploy.md#68-return-to-stock)).

### Remove the Carafe flags

```sh
# extension helper, if the files are present
bash scripts/device/kindle-ssh.sh 'sh /mnt/us/.eink-sdk/usr/lib/kppmods/extensions/scribe-toolkit/scripts/navigation.sh clear'

# direct removal
bash scripts/device/kindle-ssh.sh 'rm -f /var/local/ENABLE_KPP_CHROME /var/local/ENABLE_UX_REFRESH /var/local/KINDLE_FEATURE_1479342'

# quickstepd reads these at startup, so reboot after changing them
bash scripts/device/kindle-ssh.sh 'sync; reboot'
```

## 9.2 Clear KPP crash data

`clear-kpp-crash-data.sh` is a cleanup utility, **not** a recovery tool. It
removes stock indexer/dmcc diagnostics that accumulate in `/mnt/us`:

- `/mnt/us/Indexer_Dump_*.txt`
- `/mnt/us/documents/<Mon_DD_HH.MM.SS_YYYY>.txt`
- `/mnt/us/documents/<Mon_DD_HH.MM.SS_YYYY>.tgz`
- the matching `.sdr` sidecar directories

It deletes only names that match those exact patterns. Use it when repeated
indexer/dmcc reports clutter the library or fill the user partition. Do not use
it for a blank/crash-looping UI; use 9.1 or [06.8](06-deploy.md#68-return-to-stock)
for that.

Run a dry run first:

```sh
bash scripts/device/kindle-scp.sh scripts/device/clear-kpp-crash-data.sh /tmp/clear-kpp-crash-data.sh
bash scripts/device/kindle-ssh.sh 'sh /tmp/clear-kpp-crash-data.sh --dry-run'
```

Then either run it once or install it as a library scriptlet:

```sh
bash scripts/device/kindle-ssh.sh 'sh /tmp/clear-kpp-crash-data.sh'

# or install it for the library
bash scripts/device/kindle-scp.sh scripts/device/clear-kpp-crash-data.sh /mnt/us/documents/clear-kpp-crash-data.sh
```

Tap **Clear KPP crash data** in the library to run the installed scriptlet.

The deletion boundaries are covered by the offline test
`tests/test-clear-kpp-crash-data.py`; the history is in
[knowledge/2026-12-02-clear-kpp-crash-data.md](../knowledge/2026-12-02-clear-kpp-crash-data.md).

## 9.3 Build and host

| Symptom | Cause | Fix |
| --- | --- | --- |
| `toolchain missing at ...` | Bootlin/koxtoolchain not wired | Run `scripts/build/wsl-fetch-bootlin.sh` + `wsl-wire-bootlin.sh` |
| `file` says x86-64 | CMake used the host compiler | Set `KPPMODS_TOOLCHAIN_ROOT`; re-run with `--clean` |
| `GLIBC_2.36` or newer in payload | Wrong toolchain | Rebuild with Bootlin/koxtoolchain; do not deploy |
| `npm ci` fails / engine error | Node 16 on kppmods | Use Node 24 for the kppmods build |
| Metro crash in an app | Node newer than 16.20.2 | Use Node 16.20.2 only for `react-kindle` apps |
| `init-dependencies.sh` hangs | Git SSH auth for submodules | `git config --global url.https://github.com/.insteadOf git@github.com:` |
| `kppmods submodule is missing` | Not initialized | `git submodule update --init kppmods` |
| Build mirror stale | Edited Windows source without sync | Add `--sync-from-windows` |
| Disk full in WSL | VHD grows; host may be full | Check `df -h /mnt/c`; compact the VHD separately |
| `cmake` not found | `wsl-install-deps.sh` not run | Run it, or install cmake ≥ 3.25 |

## 9.4 Device SDK and deploy

| Symptom | Cause | Fix |
| --- | --- | --- |
| Deploy aborts before upload | `/mnt/us/.eink-sdk` missing | Bootstrap the SDK: [04-device-sdk.md](04-device-sdk.md) |
| `kppmod: not found` after bootstrap | Bootstrap installs opkg, not kppmods | Deploy the payload, or `opkg install kppmods` |
| `USB file transfer is active` | Userstore busy | Eject USB storage; retry |
| `A unique Kindle or Kobo userstore` | `/mnt/us` not mounted | Eject USB storage; check `/proc/mounts` |
| Deploy says `dist payload missing` | Build not run or wrong target | Build first; check `DIST_HF`/`DIST_PW2` |
| UI reverts after reboot | `/var/run` wiped by design | Run `control/activate` + `kppmods-start` |
| Files exist but KPP cannot see them | Link manifest missing | Deploy with the script; it regenerates `manifests/kppmods.links` |
| `scp` protocol error | Old SSH server | Use `scp -O` (the scripts do) |
| SSH key permission error | Key under `/mnt/c` | The scripts stage it to `~/.ssh` with 600 |

## 9.5 Runtime and UI

| Symptom | Cause | Fix |
| --- | --- | --- |
| `kppmod status` empty / SSH stalls | Broker still preparing after reload | Wait; re-check `pending_jobs`; do not redeploy |
| Native errors for one extension | Firmware build mismatch | Use the matching 5.20.3 build; inspect `kppmod status` |
| Phantom tab freezes KPP | Stale payload contains removed extensions | Rebuild and deploy the current `dist` |
| Extension missing from list | Not in `release.json` | Add it and rebuild (default builds only listed extensions) |
| KPM entry unavailable | Jailbreak is incomplete or KPM/sqlite3 is missing | Verify `/var/local/kmc/bin/kpm` and `/usr/bin/sqlite3`; re-run the jailbreak if missing |
| Quick tools SSH does nothing | No dropbear on stock firmware | Install KOReader, or retarget the key/binary |
| Browser says unsupported | Build ID/digest mismatch | Use the matching firmware; do not force the patch |
| Scribe Toolkit toggle has no effect | Missing asset/weblab/account | Read the toggle's row in [07-extensions.md](07-extensions.md) |
| Settings not persisted | State dir reset/removed | Restore `/mnt/us/.eink-sdk/var/lib/kppmods` from backup |
| `kppmod enable` fails | Dependency not installed | Enable the `needs` packages first |

## 9.6 Emulator

| Symptom | Cause | Fix |
| --- | --- | --- |
| First boot seems hung | TCG + framework start | Wait; use `wsl-emu-watchdog.sh`; do not redeploy |
| QEMU submodule 404 | Upstream pin orphaned | Run `scripts/emulator/wsl-emulator-qemu-tip.sh` |
| `kindletool` fatal on stdin | `wsl --exec` broken pipe | Install the wrapper (`wsl-emulator-tools.sh`) |
| Screenshot conversion fails | No libpng in QEMU | Capture PPM; convert with `scripts/tools/convert-shot.py` |
| `kppmod` empty after reload | Broker preparing | Wait and re-check |
| SSH connection refused | Instance not running / wrong port | Start it; use `EMU_SSH_PORT` from `.env` |
| GUI window does not open | QEMU built without SDL | Run `scripts/emulator/wsl-emu-sdl.sh` |

## 9.7 Diagnostic commands

```sh
# Host: what did I build?
. scripts/lib/kindle-env.sh
file "$DIST_HF/usr/bin/kppmod"
readelf -V "$DIST_HF/usr/bin/kppmod" | grep -o 'GLIBC_[0-9.]*' | sort -uV | tail

# Device: what is installed and healthy?
bash scripts/device/kindle-ssh.sh '
  . /var/local/kindle-opkg/env
  kppmod list
  kppmod status
  tail -n 80 /var/log/messages | grep -i -e kppmod -e lipc -e "ui:error"
'
```

For a new failure, record the symptom, evidence, root cause and fix in a dated
note under `knowledge/`, then add it to the index.
