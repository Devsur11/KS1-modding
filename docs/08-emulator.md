# 8. Emulator (optional)

The emulator is a **last resort**. It is slow (TCG), first boot can take about
half an hour, and the real device gives better evidence. Use it when you need
to try something without touching hardware, or when the real device is not
available.

## 8.1 Two copies

| Copy | Purpose |
| --- | --- |
| `eink-emulator/` submodule | Pristine upstream record, pinned in this repo |
| `EMU_DIR` in WSL (default `~/eink-emulator`) | The runner used to create instances and boot QEMU |

The submodule is not the runner. `scripts/emulator/wsl-emulator-setup.sh`
clones/updates the WSL copy. `EMU_DIR` and the other emulator values are set in
`.env`; see [02-host-setup.md](02-host-setup.md#26-create-and-edit-env).

## 8.2 First-time setup

The QEMU submodule URL uses SSH; configure the HTTPS rewrite once (the setup
script also does this):

```sh
git config --global url.https://github.com/.insteadOf git@github.com:
```

Then run the setup scripts:

```sh
bash scripts/emulator/wsl-emulator-setup.sh
bash scripts/emulator/wsl-emulator-tools.sh
bash scripts/emulator/wsl-emulator-qemu-tip.sh
```

- `wsl-emulator-setup.sh` installs QEMU build deps, sets the Git rewrite, builds
  and installs `kindletool`, clones the runner and initializes the QEMU
  submodule.
- `wsl-emulator-tools.sh` installs the `kindletool` stdin-safe wrapper and
  ensures the QEMU submodule is present.
- `wsl-emulator-qemu-tip.sh` pins QEMU to the `eink-emulator` branch tip
  (`b75b93c`). Upstream `.gitmodules` still names `0b90580`, which GitHub no
  longer serves; the runner keeps a local commit instead.

Firmware images are not committed. Import one only if you have it:

```sh
# set EMU_UPDATE_BIN in .env, then:
bash scripts/emulator/import-firmware.sh
```

Create the persistent machine after the firmware is available:

```sh
bash scripts/emulator/create-instance.sh
```

That uses `EMU_MACHINE`, `EMU_MODEL`, `EMU_PROFILE` and `EMU_FIRMWARE` from
`.env` (defaults: `scribe1-demo`, `kindle-scribe-1`, `dvt`, `5.20.3`).

## 8.3 The instance

The default instance (edit in `.env` if you use another):

| Property | Value |
| --- | --- |
| Machine | `EMU_MACHINE` (sample `scribe1-demo`) |
| Model | `kindle-scribe-1` |
| Profile | `dvt` |
| Firmware | 5.20.3 (same hard-float ABI and libc 2.35 as the device) |
| Base | stock + auto-opkg, no `--jbsh` |
| SSH | `$EMU_USER@$EMU_HOST:$EMU_SSH_PORT` (Wi-Fi `EMU_WIFI_SSH_PORT`) |
| Key | `EMU_KEY` (default `$EMU_DIR/build/ssh/id_ed25519`) |
| QMP socket | `$EMU_DIR/machines/$EMU_MACHINE/$EMU_MACHINE.qmp.sock` |

It is not running by default. Create it once with
`bash scripts/emulator/create-instance.sh` if it does not exist (`eink list`
shows the machines). The emulator ports deliberately avoid the real Kindle's
SSH port.

## 8.4 Run it

Headless (blocks until QEMU quits):

```sh
bash scripts/emulator/run.sh
```

Graphical (WSLg window):

```powershell
.\scripts\windows\Emu-Graphical.ps1
```

Throwaway run that discards disk changes:

```sh
bash scripts/emulator/run.sh -- -snapshot
```

Stop a run with:

```sh
# in WSL, from the repository root
. scripts/lib/kindle-env.sh
cd "$EMU_DIR" && python3 scripts/eink-qmp.py --machine "$EMU_MACHINE" quit
```

`run` blocks forever; closing the window or QMP is the only exit.

## 8.5 Deploy to the emulator

`--emulator` switches the deploy script to the `EMU_*` connection:

```sh
bash scripts/device/kindle-deploy.sh --emulator
bash scripts/device/kindle-backup.sh --emulator
```

`scp` needs `-O` on this SSH build; the wrapper already does that.

## 8.6 Verify and screenshot

```sh
bash scripts/device/kindle-ssh.sh --emulator '. /var/local/kindle-opkg/env; kppmod status'
```

Capture the screen (PPM only; this QEMU build has no libpng):

```sh
bash scripts/emulator/wsl-emu-verify.sh
```

`wsl-emu-verify.sh` writes `/tmp/emu-kppmods.png`. To capture manually:

```sh
. scripts/lib/kindle-env.sh
cd "$EMU_DIR"
python3 scripts/eink-qmp.py --machine "$EMU_MACHINE" screendump /tmp/emu.ppm
python3 /path/to/kindle-modding/scripts/tools/convert-shot.py /tmp/emu.ppm /tmp/emu.png
```

## 8.7 After a guest reboot

Re-run activation:

```sh
bash scripts/device/kindle-ssh.sh --emulator 'sh /mnt/us/.eink-sdk/control/activate && /var/run/eink-sdk/usr/bin/kppmods-start'
```

The instance persists on disk. Do not redeploy just because the UI reverted.

## 8.8 Recovery helpers

`scripts/emulator/` also contains diagnostic probes:

| Script | Purpose |
| --- | --- |
| `wsl-emu-check.sh` | Display state and guest framework processes |
| `wsl-emu-diag.sh` | `kppmod status` / `list` / start output |
| `wsl-emu-deepdiag.sh` | Upstart jobs, broker health, native status files, messages |
| `wsl-emu-kpp.sh` | KPP jobs, mounts, cache paths |
| `wsl-emu-ui.sh` | LIPC current/top/active app and UI errors |
| `wsl-emu-cli.sh` | `kppmod` CLI behavior and exit codes |
| `wsl-emu-watchdog.sh` | Sleep, then print serial/boot markers |
| `wsl-emu-verify.sh` | Pending jobs + screenshot |
| `wsl-emu-sdl.sh` | Rebuild QEMU with SDL display support |
| `run.sh` | Run the emulator using `EMU_*` from `.env` |

All read `EMU_*` from `.env`; command-line arguments override.

## 8.9 Known deviations (do not "fix")

- QEMU is pinned to the branch tip; the upstream pin is orphaned.
- `kindletool` needs the `/dev/null` stdin wrapper under `wsl --exec`.
- `kppmod status` / `list` print empty while the broker is preparing after a
  reload; SSH can stall under first-boot load. Both are transient.
- The guest reports "KPP did not register with LIPC" briefly after a reload
  under TCG.
- Graphical mode requires the SDL rebuild (`wsl-emu-sdl.sh`,
  `SDL2-devel`).
