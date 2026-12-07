# 8. Emulator (optional)

The emulator is a **last resort**. It is slow (TCG), first boot can take about
half an hour, and the real device gives better evidence. Use it when you need
to try something without touching hardware, or when the real device is not
available.

## 8.1 Two copies

| Copy | Purpose |
| --- | --- |
| `eink-emulator/` submodule | Pristine upstream record, pinned in this repo |
| `~/eink-emulator` in WSL | The runner used to create instances and boot QEMU |

The submodule is not the runner. `scripts/emulator/wsl-emulator-setup.sh`
clones/updates the WSL copy.

## 8.2 First-time setup

```sh
bash scripts/emulator/wsl-emulator-setup.sh
bash scripts/emulator/wsl-emulator-tools.sh
bash scripts/emulator/wsl-emulator-qemu-tip.sh
```

- `wsl-emulator-setup.sh` installs QEMU build deps, builds/installs
  `kindletool`, clones the runner and initializes the QEMU submodule.
- `wsl-emulator-tools.sh` installs the `kindletool` stdin-safe wrapper and
  ensures the QEMU submodule is present.
- `wsl-emulator-qemu-tip.sh` pins QEMU to the `eink-emulator` branch tip
  (`b75b93c`). Upstream `.gitmodules` still names `0b90580`, which GitHub no
  longer serves; the runner keeps a local commit instead.

Firmware images are not committed. Import one only if you have it:

```sh
EMU_UPDATE_BIN=/path/to/update_kindle_scribe_5.20.3.bin \
  bash scripts/emulator/wsl-emulator-qemu-tip.sh
```

## 8.3 The instance

The supported instance is `scribe1-5203dl`:

| Property | Value |
| --- | --- |
| Model | `kindle-scribe-1` |
| Profile | `dvt` |
| Firmware | 5.20.3 (same hard-float ABI and libc 2.35 as the device) |
| Base | stock + auto-opkg, no `--jbsh` |
| SSH | `root@127.0.0.1:4042` (Wi-Fi SSH `4043`) |
| Key | `~/eink-emulator/build/ssh/id_ed25519` |
| QMP socket | `~/eink-emulator/machines/scribe1-5203dl/scribe1-5203dl.qmp.sock` |

It is not running by default. Ports 4042/4043 deliberately avoid the real
Kindle's 2222.

## 8.4 Run it

Headless (blocks until QEMU quits):

```sh
wsl -d FedoraLinux-44 --exec bash -lc \
  'export PATH="$HOME/bin:$PATH" && cd ~/eink-emulator && ./eink run scribe1-5203dl --ssh-port 4042 --wifi-ssh-port 4043'
```

Graphical (WSLg window):

```powershell
.\scripts\windows\Emu-Graphical.ps1
```

Throwaway run that discards disk changes:

```sh
./eink run scribe1-5203dl --headless -- -snapshot
```

Stop a run with:

```sh
python3 scripts/eink-qmp.py --machine scribe1-5203dl quit
```

`run` blocks forever; closing the window or QMP is the only exit.

## 8.5 Deploy to the emulator

The deploy script is target-agnostic:

```sh
bash scripts/device/kindle-deploy.sh \
  --host 127.0.0.1 --port 4042 --user root \
  --key ~/eink-emulator/build/ssh/id_ed25519 \
  --target kindlehf
```

`scp` needs `-O` on this SSH build; the wrapper already does that.

## 8.6 Verify and screenshot

```sh
ssh -n -i ~/eink-emulator/build/ssh/id_ed25519 -p 4042 root@127.0.0.1 \
  '. /var/local/kindle-opkg/env; kppmod status'
```

Capture the screen (PPM only; this QEMU build has no libpng):

```sh
cd ~/eink-emulator
python3 scripts/eink-qmp.py --machine scribe1-5203dl screendump /tmp/emu.ppm
python3 /mnt/c/Users/<you>/<path>/kindle-modding/scripts/tools/convert-shot.py \
  /tmp/emu.ppm /tmp/emu.png
```

`scripts/emulator/wsl-emu-verify.sh` does both steps and writes
`/tmp/emu-kppmods.png`.

## 8.7 After a guest reboot

Re-run activation:

```sh
ssh ... 'sh /mnt/us/.eink-sdk/control/activate && /var/run/eink-sdk/usr/bin/kppmods-start'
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

All take machine/port arguments or the `EMU_MACHINE` / `EMU_SSH_PORT`
environment variables.

## 8.9 Known deviations (do not "fix")

- QEMU is pinned to the branch tip; the upstream pin is orphaned.
- WSL Git needs `url.https://github.com/.insteadOf git@github.com:` or the QEMU
  submodule hangs on SSH auth.
- `kindletool` needs the `/dev/null` stdin wrapper under `wsl --exec`.
- `kppmod status` / `list` print empty while the broker is preparing after a
  reload; SSH can stall under first-boot load. Both are transient.
- The guest reports "KPP did not register with LIPC" briefly after a reload
  under TCG.
- Graphical mode requires the SDL rebuild (`wsl-emu-sdl.sh`,
  `SDL2-devel`).
