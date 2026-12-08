# 9. Troubleshooting

Check `kppmod status`, the device log, and the relevant note in `knowledge/`
before changing anything. Most failures are one of the following.

## 9.1 Build and host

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

## 9.2 Device SDK and deploy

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

## 9.3 Runtime and UI

| Symptom | Cause | Fix |
| --- | --- | --- |
| `kppmod status` empty / SSH stalls | Broker still preparing after reload | Wait; re-check `pending_jobs`; do not redeploy |
| Native errors for one extension | Firmware build mismatch | Use the matching 5.20.3 build; inspect `kppmod status` |
| Phantom tab freezes KPP | Stale payload contains removed extensions | Rebuild and deploy the current `dist` |
| Extension missing from list | Not in `release.json` | Add it and rebuild (default builds only listed extensions) |
| KPM entry unavailable | `kmc` or `sqlite3` missing | Install `/var/local/kmc/bin/kpm` and `sqlite3` |
| Quick tools SSH does nothing | No dropbear on stock firmware | Install KOReader, or retarget the key/binary |
| Browser says unsupported | Build ID/digest mismatch | Use the matching firmware; do not force the patch |
| Scribe Toolkit toggle has no effect | Missing asset/weblab/account | Read the toggle's row in [07-extensions.md](07-extensions.md) |
| Settings not persisted | State dir reset/removed | Restore `/mnt/us/.eink-sdk/var/lib/kppmods` from backup |
| `kppmod enable` fails | Dependency not installed | Enable the `needs` packages first |

## 9.4 Emulator

| Symptom | Cause | Fix |
| --- | --- | --- |
| First boot seems hung | TCG + framework start | Wait; use `wsl-emu-watchdog.sh`; do not redeploy |
| QEMU submodule 404 | Upstream pin orphaned | Run `scripts/emulator/wsl-emulator-qemu-tip.sh` |
| `kindletool` fatal on stdin | `wsl --exec` broken pipe | Install the wrapper (`wsl-emulator-tools.sh`) |
| Screenshot conversion fails | No libpng in QEMU | Capture PPM; convert with `scripts/tools/convert-shot.py` |
| `kppmod` empty after reload | Broker preparing | Wait and re-check |
| SSH connection refused | Instance not running / wrong port | Start it; use `EMU_SSH_PORT` from `.env` |
| GUI window does not open | QEMU built without SDL | Run `scripts/emulator/wsl-emu-sdl.sh` |

## 9.5 Diagnostic commands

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
