# Stylus (canvas) keyboard on the on-screen keyboard — 2026-11-12

## Result and scope

Added `stylus-keyboard` to the `kppmods` extension set. It shows the stock
touch/pen toggle in the Kindle on-screen keyboard so a Scribe user can switch a
text field to the handwriting canvas and write with the pen.

The extension is a native preload for the `kb` Upstart job. It answers one
weblab treatment locally (`KINDLE_FEATURE_1429460` → `T1`) and leaves every other
treatment and stock visibility rule untouched. It does not add a keyboard or a
recognizer; both already exist in firmware 5.20.x.

Verified on the real Kindle (5.20.1.0.2): the toggle appears, the canvas opens,
and the live screen showed the recognized suggestions while typing in Search.
The same flow was verified on the local Scribe-1 emulator (5.20.1).

The device's stored mode was already `cnvs`, so text fields open the canvas
first; tap the keyboard icon in the toggle to return to the touch keypad. The
last choice persists in `/var/local/system/keyboard.conf`.

## User-visible problem

The stock Scribe on-screen keyboard only offered the touch keypad. The firmware
contains a canvas keyboard and handwriting recognition, but no touch/pen toggle
was visible in search, collection names or other text fields.

## Evidence and root cause

The keyboard is a GTK2 application, not part of KPP's React UI:

- `/usr/bin/kb` (process `kb`, Upstart job `kb`) and `/usr/lib/libkb.so.1.0`.
- HWR library `/usr/lib/libKindleHWRCanvasShared.so`, MyScript `libiink.so`,
  daemon `hwrd`, data under `/pdata/hwr/recognition-assets/`.
- The keyboard contains the toggle widgets (`keyboard.touch.button`,
  `keyboard.hwr.button`) and canvas client `HWRCanvasKeyboard`.

`should_hide_input_mode_buttons()` in `libkb.so` is the visibility gate. It:

1. Hides the toggle for numeric keyboards, OOBE and VoiceView/ASR.
2. Otherwise queries weblab treatment `KINDLE_FEATURE_1429460` and shows the
   toggle only when the result is `T1`.

The real device currently returns the control treatment (`C`), so the toggle is
hidden. Disassembly of the function and the strings `TOUCH_KB`,
`HWR_CANVAS_KB`, `T1` and `KINDLE_FEATURE_1429460` confirmed the comparison.

The HWR controller also validates two paths before initializing:

- `/pdata/hwr/recognition-assets/resources/<locale>/`
- `/pdata/hwr/recognition-assets/conf-normal/<locale>.conf`

The real Kindle has both for `en_US` (and other shipped locales). The emulator
image has no `/pdata/hwr` at all, which is why a test fixture was needed there.

### Failed/insufficient approach

Changing `"keyboard_mode"` in `/var/local/system/keyboard.conf` from `typed` to
`cnvs` and restarting `kb` did **not** show the toggle or open the canvas. That
value only persists the last selected mode; it is not the feature gate. The
stock treatment must still resolve to `T1`, and the HWR assets must validate.

## Final implementation

Code commit in the separate `kppmods` checkout:
`6339e5f` — "Enable the stock canvas (stylus) keyboard on Scribe", branch
`kindle-modding/retitle-workplace`.

Files:

- `extensions/stylus-keyboard/manifest.json` — native preload:
  `"native": {"kb": ["lib/libkppmods-stylus-keyboard.so"]}`.
- `extensions/stylus-keyboard/native/stylus-keyboard.cpp` — interposes
  `kindle::keyboard::WeblabClient::getTreatment` and
  `getTreatmentWithTrigger` via their mangled symbols, returns `T1` for
  `KINDLE_FEATURE_1429460`, and forwards all other treatments through
  `dlsym(RTLD_NEXT, ...)`.
- `extensions/stylus-keyboard/native/CMakeLists.txt` — builds the preload.
- `release.json` — adds the package to the normal release build.

`libkb.so` calls the treatment methods through its PLT, so the preloaded
definition wins without modifying firmware files. The extension does not fake
HWR asset validation; on the real device the assets are present.

### Why only the treatment hook

An earlier prototype forced `should_hide_input_mode_buttons()` to return `0`.
That showed the toggle on the emulator but would also show it in numeric fields,
during OOBE and with VoiceView, where stock firmware hides it. The final version
only changes the weblab answer, preserving those conditions.

## Build

Use the existing Bootlin `kindlehf` toolchain and Node 24 only for UI work.
Incremental build:

```sh
cd ~/kppmods
export KPPMODS_TOOLCHAIN_ROOT=~/kindle-toolchain/arm-kindlehf-linux-gnueabihf
cmake --preset kindlehf
cmake --build --preset kindlehf --target kppmods-extension-stylus-keyboard
cmake --install build/kindlehf --component extension-stylus-keyboard \
  --prefix /tmp/stylus-ext
```

The built library exports the two expected mangled symbols and requires at most
`GLIBC_2.34`, matching the device's glibc 2.35. The installed payload is
`usr/lib/kppmods/extensions/stylus-keyboard/` with `manifest.json`, `README.md`
and `lib/libkppmods-stylus-keyboard.so`.

## Validation

- Real device read-only: `/pdata/hwr/recognition-assets/resources/en_US` and
  `conf-normal/en_US.conf` exist. `/usr/lib/libkb.so.1.0` and `/usr/bin/kb` md5
  match the emulator copies exactly (`730e71f4…` and `962c2d6d…`), so the
  analyzed gate and symbols are the deployed ones.
- Emulator (Scribe 1, 5.20.1): installed the extension payload into the SDK
  store, regenerated links, and started `kb` with the runtime's preload path.
  `/proc/<kb>/maps` contained the extension library.
- Emulator `/var/log/messages` showed
  `I def:kb:treatment=T1 enabled=1:hwr: weblab treatment`, then
  `HWR assets validated successfully`, `Initializing keyboard controller with
  language en_GB`, and after tapping the pen icon
  `Opening HWR Keyboard canvas` / `HWR input mode opened successfully`.
- Emulator screenshots showed the keyboard/pen toggle above the keyboard and
  the canvas with "Write here using your stylus".
- `STYLUS_KB_DEBUG=1` showed the stock treatment was `C` and the original
  `getTreatmentWithTrigger` still resolved (`debug stock=1 'C'`), proving the
  forwarding path does not disable other treatments.
- The emulator has no real HWR model data. Empty `resources/<locale>` and
  `conf-normal/<locale>.conf` entries were created only to pass `stat64` during
  UI testing, then removed. Actual handwriting recognition was not exercised on
  the emulator; the real device ships the real assets.
- Real device read-only checks before install: `libkb.so` and `kb` md5 matched
  the analyzed emulator copies, and the en_US HWR resource plus config existed.
- Real-device install used the minimal path: PC backup
  `backups/kindle-backup-20261112-205600.tgz`, device backup
  `/mnt/us/.eink-sdk-backup-20261112-205617`, copy of the three extension files
  into `/mnt/us/.eink-sdk/usr/lib/kppmods/extensions/stylus-keyboard`,
  regeneration of `manifests/kppmods.links`, then `control/activate` and
  `kppmods-start`.
- Real-device `/var/log/messages` showed `treatment=T1 enabled=1`, `HWR assets
  validated successfully` for `en_US`, `Opening HWR Keyboard canvas`, and
  `HWR input mode opened successfully` on repeated keyboard open/close cycles.
- A live framebuffer read (8 bpp, 1872x4960, stride 1872) showed the Search field
  with typed text and the canvas keyboard with the pen toggle selected and
  recognized suggestions (`that`, `what`, `than`, `chat`, `hat`, …). This is the
  user-visible confirmation that stylus keyboard mode is enabled on the device.
- Final `kppmod status`: `stylus-keyboard` 1.0.0 enabled, `pending_jobs` empty,
  native errors 0 for `kppmainapp` and `statusbar`. The built library
  (`md5 16030534…`) is byte-identical in the SDK store and the active runtime
  snapshot, and `kb` has it mapped.

### Footer incident during installation

After the first activation the KPP bottom navigation bar was missing. `kppmod
status` was clean and `pending_jobs` was empty, but the UI host's `ui:ready`
event reported `tabs: []`; the enabled package set did not include the disabled
`launcher`/`workplace-tab` packages. `kppmod reload` restarted KPP and restored
the footer (Home, Library, Workplace, More). The user subsequently reported the
footer issue resolved by itself after closing Search. The extension is
native-only and does not touch KPP chrome; treat this as a transient KPP UI
state after a runtime restart. If it recurs, reload KPP once and verify the
footer before concluding the extension caused it.

## Deployment and rollback

Deployed to the real Kindle on 2026-11-12 with the minimal extension-only path
described above. Backups:

- PC: `backups/kindle-backup-20261112-205600.tgz`
- Device: `/mnt/us/.eink-sdk-backup-20261112-205617` (extension store, links
  manifest and `/var/lib/kppmods`).

Use the normal kppmods build/deploy flow (`build-kindlehf.sh`,
`kindle-deploy.sh`, which backs up first) for future releases. Activation
restarts `kb` with `LD_PRELOAD`, which is how the preload reaches the process.
After a native-only extension is added, check the KPP footer; if it is missing
after the restart, run `kppmod reload` once.

Disable `stylus-keyboard` and apply (or remove the package and reload) to restore
the stock keyboard at the next `kb` restart. Select the keyboard icon in the
keyboard to write `"keyboard_mode": "typed"` back if the canvas should not be the
last-used mode.

If `initctl reload-configuration` fails (seen transiently on the emulator),
activation can leave `pending_jobs`; re-run activation after Upstart responds.
Do not redeploy blindly.

## Limitations

- Only the native `com.lab126.keyboard` is affected; apps that draw their own
  keyboard ignore this.
- HWR language coverage and recognition quality are stock. Missing assets keep
  the keyboard in touch mode.
- The toggle is intentionally still hidden for numeric fields, OOBE and
  VoiceView.
- If `kb` is restarted by another component without the kppmods environment, the
  preload is absent until the next kppmods activation/reload. Kppmods currently
  publishes the Upstart environment for `framework`, `webreader`, `statusbar` and
  `kppmainapp`; `kb` receives it from `restartJob()` at activation.

## Repository references

- `kppmods` commit `6339e5f` (extension, manifest, native build, release entry).
  Follow-up `ba79d65` documents usage and mode persistence.
- Workspace knowledge commit for this note and the index entry.
- Local evidence kept untracked in `kppmods/.cache/stylus-keyboard/`
  (`emulator-status.json`, `emulator-kb.log`); screenshots were inspected but
  not committed.
