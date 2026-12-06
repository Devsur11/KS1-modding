# 2026-12-06 — New navigation on Kindle Scribe (2022)

## Goal

Determine whether the Carafe navigation UI shown in the supplied 5.20.3
screenshots (left sidebar, task switcher, swipe-up to exit) is present on the
Kindle Scribe 1 (2022) and add a kppmods extension that enables it.

## Evidence

Both supplied 5.20.3 recovery images were unpacked with WSL `kindletool`:

| Image | Platform | `KPPMainApp.js.hbc` SHA-256 | `app/bin/KPPMainAppV2` SHA-256 |
| --- | --- | --- | --- |
| `update_kindle_scribe_5.20.3.bin` | Bellatrix3 | `411e923b…c66c` | `9db457ee…2c2b` |
| `update_kindle_scribe_3rd_generation_5.20.3.bin` | Platpa6 | `411e923b…c66c` | `9db457ee…2c2b` |

The UI bytecode and native KPP host are byte-identical. The 2022 update is not
missing the new UI; the same native binary contains:

- `KPPNavigation`, `KPPTaskSwitcher`, `SwipeUpClose`, `CARAFE_TASK_SWITCHER`
- `ReaderFeatureFlagsImpl::isCarafeNavigationEnabled()` → feature `0x66`
- `ReaderFeatureFlagsImpl::isCarafeTaskSwitcherEnabled()` → feature `0x9f`
- `createCarafeFeatureGroup` and its external dependencies

The host binary builds four local weblab entries in `main()`:

| Weblab ID | Local override file | Group |
| --- | --- | --- |
| `KINDLE_FEATURE_1413444` | `/var/local/DISABLE_KPP_RN_TYPEFORGE` | — |
| `KINDLE_FEATURE_1479342` | `/var/local/KINDLE_FEATURE_1479342` | — |
| `KINDLE_FEATURE_1454098` | `/var/local/ENABLE_KPP_CHROME` | `carafe` |
| `KINDLE_FEATURE_1386484` or `KINDLE_FEATURE_1458395` | `/var/local/ENABLE_UX_REFRESH` | `carafe` |

The configured treatment value is `T1` (control value `C`). On the 5.20.1
emulator image, `/var/local/ENABLE_KPP_CHROME` exists as an empty
`framework:javauser` file, confirming these are normal local weblab override
files.

## Final mechanism (2026-12-07)

The shipped design is the three real local weblab override files plus the
RAM-only gate patch. A fully RAM-only implementation was ruled out: KPP's
`WeblabFeatureFlagManager` checks whether the override file exists before it
reads the treatment, so interposing `access`/`stat`/`open` did not change the
`exists: no` result, and broader libc hooks crashed KPP when a book was opened
(commit `d663dbc`). The real files are the only reliable switch for the KPP
side. `new-navigation-ram` still patches the in-memory feature getters and the
`library_rearch` weblab, which cannot be expressed as a local file.

- `new-navigation` writes `T1` to the three files. Stock metadata is
  `0664 framework:javausers`; an existing file is truncated so its metadata is
  preserved, a new file is created with that owner/mode.
- The backup is `/mnt/us/kppmods-navigation-flags-backup/`, with a `.meta`
  sidecar (`uid gid mode`) because vfat cannot store Unix metadata. Every flag
  gets one, so an absent flag is `.absent` + `.meta`. `disable` restores the
  content and reapplies the metadata. The script detects `javausers` vs
  `javauser` from `/etc/group`.
- `clear` removes the three flags and the backup directory. Run `clear` then
  `enable` once to record the true stock state (all absent) before the first
  real enable. This avoids recording an earlier test's `T1` value as "stock".
- `/mnt/us/kppmods-navigation-flags.sh` is the standalone copy of the script.
  It survives a reboot and works without kppmods.
- `new-navigation-ram` keeps only the in-memory gate patch and the
  `AM_IGNITE_LIBRARY_REARCH_EINK_1291637` weblab override. Its UI hook
  auto-restarts quickstepd with the qsd shim after KPP readiness and retries
  up to four times, 30 seconds apart.
- A boot without kppmods never loads the RAM patch. The three flag files are
  stock weblab overrides, not boot dependencies; the stock 5.20.3 UI boots with
  them present. `clear` is the recovery path.

Validation: `sh -n` on both scripts; the shell fixture prints
`NAV_FLAGS_TEST_OK` (enable/disable/clear, mode preservation and true-absent
recording); ESLint passes on both UI entry points. Final real-device state:
all three files contain `T1` with `0664 framework:javausers`, quickstepd maps
`libkppmods-carafe-qsd.so`, and `kppmod status` reports `errors: 0`.

### Disable test and RAM-patch scope (2026-12-07)

The real-device enable/disable/re-enable test exposed two defects:

1. **The RAM companion kept Carafe enabled after the flags were removed.**
   With `new-navigation.enabled=false`, the three flags were removed and KPP
   logged `Flag file /var/local/ENABLE_UX_REFRESH exists: no` and
   `... ENABLE_KPP_CHROME exists: no`, but it still logged
   `Group carafe precondition ENABLE_KPP_CHROME: enabled` and
   `library_rearch: enabled`. The left Carafe rail stayed on screen; only the
   top-bar `Home` title disappeared. Cause: `libkppmods-carafe-ram.so` patched
   `isCarafeNavigationEnabled`/`isCarafeTaskSwitcherEnabled` and forced the
   Carafe feature IDs in `getTreatment`, so the flags were no longer the only
   switch.
   Fix: the preload now patches only the library-rearch/FeatureUtils gates and
   returns `T1` only for `AM_IGNITE_LIBRARY_REARCH_EINK_1291637`. The Carafe
   getters and local feature IDs are left to the real flag files.
2. **Absent-flag `.meta` recorded gid 0.** `id -g javausers` is invalid (that
   is a group, not a user), so the sidecar was `9000 0 664`. The stock value
   is `9000 150 664` (`framework:javausers`). Fix: parse `/etc/group` for the
   group's gid.

The fixes were redeployed as build `20261207-003123` and the disable test was
repeated. With the flags removed and KPP reloaded, the capture showed the
classic stock UI (bottom Home/Library/Workspace/More bar, no Carafe rail);
re-enabling restored the rail and the `Home` title. The regenerated backup
contained `.absent` + `.meta` for all three with `9000 150 664`, and
`kppmod status` reported `errors: 0`. Captures:
`kppmods/.cache/nav/stock2-late-0-0.png` and
`kppmods/.cache/nav/carafe2-late-0-0.png`.

## Extension

Added `kppmods/extensions/new-navigation/`:

- `main.jsx` — Settings → Mods submenu with a toggle, reload row and status text.
- `scripts/navigation.sh` — backs up, writes `T1`, restores, and schedules
  `kppmod reload`.
- `README.md` — what it changes and how to roll back.

The extension is listed in `kppmods/release.json`. On activation it compares the
persisted `enabled` setting with the files on disk, applies or restores as
needed, then restarts KPP once. A marker at
`/mnt/us/kppmods-navigation-flags-backup/enabled` prevents auto-reload loops.

The three files it writes are:

```text
/var/local/ENABLE_KPP_CHROME
/var/local/ENABLE_UX_REFRESH
/var/local/KINDLE_FEATURE_1479342
```

Each contains exactly `T1`. Existing contents are stored under
`/mnt/us/kppmods-navigation-flags-backup/` (with `.meta` sidecars for the
ownership/mode that vfat cannot hold) and restored by the toggle.

## Validation

- `npx eslint extensions/new-navigation/main.jsx --max-warnings=0` passes.
- `./build-kindlehf.sh --sync-from-windows` succeeds; the packaged extension is
  at `dist/kindlehf/usr/lib/kppmods/extensions/new-navigation/`.
- Shell script tested with `KPP_NAV_ROOT` against a temporary tree: enable wrote
  `T1`, status returned `enabled`, disable restored the original empty file and
  removed the newly created files.

## Not yet verified

- The real Kindle was offline during this work (`<kindle-ip>:2222` timed
  out), so the extension has not been deployed and the new sidebar has not been
  seen on the 2022 hardware.
- A temporary 5.20.3 Scribe 1 machine was imported and booted (`scribe1-5203`).
  Its fresh `/var/local/CHROME_CONFIG` contained
  `isKPPChromeEnabled=true` and `chromeReleaseVersion=2`. KPP main then crashed
  under TCG before rendering the UI
  (`/var/local/crash/crash_KPPMainAppV2-5227.log`), so the emulator gave no
  visual proof either way. The 5.20.1 firmware directory was restored afterward.
- The 5.20.3 image was later re-imported from FTVDB into
  `firmware/versions/kindle-scribe-1/5.20.3` and booted as `scribe1-5203dl`.
  Stock UI (Home/Library/Notebooks/More, signed-out welcome screen) appeared
  after roughly 40 minutes under TCG. Writing the three `T1` flags produced:
  `Group carafe precondition ENABLE_KPP_CHROME: enabled` and
  `group carafe: precondition library_rearch not met (state=pending)`.
  The `AM_IGNITE_LIBRARY_REARCH_EINK_1291637` weblab returns empty on the
  signed-out emulator, so Carafe stays disabled there. This is account/weblab
  state, not a missing UI. A preload attempt to force
  `FeatureDependencyRegistry::arePreconditionsMet` was abandoned because the
  emulator's GM weblab surface disables local overrides. Later tests did obtain
  a Carafe sidebar screenshot after forcing the dependency.
- A test-only on-disk patch of `FeatureDependencyRegistry::arePreconditionsMet`
  (return true) with the three `T1` flags produced the new sidebar on the
  5.20.3 emulator: the left rail showed profile, Home, Library, Notebooks,
  Collections, Store and Search, with the "Home" top bar. An Application Error
  dialog also appeared because the test patch forced every feature group's
  preconditions, not only `carafe`. This confirms the UI is present and the
  flags are the right switch. The stock `KPPMainAppV2` was then restored
  (`md5 300c3140699f97113e89fd016b692bd8`) and KPP restarted.
- A second test replaced only the `library_rearch` dependency string with
  `bacchus_ndp` (the other carafe dependencies were already satisfied). This
  also produced the sidebar, with the same unrelated Application Error dialog
  left over from the restart. The stock binary was restored again afterward.

The remaining real-world requirement is the `library_rearch` precondition:
the `AM_IGNITE_LIBRARY_REARCH_EINK_1291637` weblab must resolve to `T1` on the
signed-in device. On the signed-out emulator it is empty, which is why the
sidebar needs the test patch. If a real 2022 device has that weblab off, the
extension will need a targeted `library_rearch` native patch in addition to the
three Carafe flag files.

The shipped extension deliberately stays flags-only. The binary patches above
were test-only and were removed from the extension after they filled the
emulator's small root filesystem; the stock binary is restored.

## RAM-only implementation (2026-12-06)

`kppmods/extensions/new-navigation-ram/` is the file-free variant requested
after the flags-only extension. It never creates or changes a file under
`/var/local`, `/app` or the root filesystem.

Code commits: `kppmods` `d3e8be7` ("Add RAM-only new navigation gate patch")
and `0cdb089` (file-free replacement note and manifest version 1.1.0).

It ships `lib/libkppmods-carafe-ram.so` as both a `kppmainapp` preload and a
`kppmod_init_v2` module. The preload constructor runs before `main()` and:

1. Reads `/proc/self/exe` and parses its `.dynsym` (no addresses in source).
2. Discovers 30 gates by symbol name: 12 `isCarafeNavigationEnabled`, 2
   `isCarafeTaskSwitcherEnabled`, 14 library-rearchitecture gates
   (`WeblabUtils::IsLibraryRearchEnabled`, the `IgniteUtils`/`IgniteFramework`
   family, `LibraryRearchModuleEnabled`) and 2 `FeatureUtils` gates.
3. Fails closed unless the expected families are present, no name maps to two
   addresses, every gate is inside an executable segment and the
   `library_rearch` dependency string is unique.
4. Rewrites each gate entry to `movs r0,#1; bx lr`, flushes the instruction
   cache and restores `R-X` protection.

The same library interposes
`ksdk::weblabmanager::WeblabClient::getTreatment` and
`getTreatmentNoTrigger` from `/app/lib/libKSDKWeblabManager.so`. While the gate
patch is active it returns `T1` for
`AM_IGNITE_LIBRARY_REARCH_EINK_1291637`; every other weblab is forwarded to the
stock function. This replaces the earlier test-only
`library_rearch` → `bacchus_ndp` string overwrite.

Emulator evidence (`scribe1-5203dl`, 5.20.3, TCG):

- `/var/tmp/carafe-ram.log` from the preload:
  `nav=12 task=2 library=14 feature=2 gates=30`.
- The interposition log shows repeated
  `hook getTreatmentNoTrigger weblab=AM_IGNITE_LIBRARY_REARCH_EINK_1291637 result=T1`
  entries in `KPPMainApp`.
- The three pre-existing test files (`/var/local/ENABLE_KPP_CHROME`,
  `/var/local/ENABLE_UX_REFRESH`, `/var/local/KINDLE_FEATURE_1479342`) were
  moved to `/var/tmp/nav-flags-backup/` for the final runs, so the test was
  genuinely file-free. The new sidebar still appeared (left rail: profile,
  Home, Library, Notebooks, Collections, Store, search; "Home" top bar).
- The same result was obtained twice: once with a manual `LD_PRELOAD` and once
  after a normal `kindle-deploy.sh` + runtime activation, where Upstart's
  `LD_PRELOAD` was composed by the kppmods runtime and contained
  `.../new-navigation-ram/lib/libkppmods-carafe-ram.so`.
- Packaged artifact md5 `f8488f5e6276179cee15b79c04a309e4`, max required glibc
  `GLIBC_2.34` (device has 2.35). `kppmod status` reports `native: []` (no
  native errors).
- Screenshots: `kppmods/.cache/final-clean.png` (manual preload) and
  `kppmods/.cache/pkg-clean.png` (deployed extension).
- A hard-coded test patch of only the dependency string produced the sidebar
  earlier (`bacchus_ndp: enabled`); that is the control for the UI, not the
  final implementation.
- KPP takes **13-15 minutes** to reach the UI after a restart under TCG. A
  blank white screen with the e-ink status bar for the first ten minutes is not
  a failure and must not be "fixed" by another restart or redeploy. The
  `Application Error` dialog can be a stale launcher dialog; tapping Close
  reveals the UI when it is ready.

Packaging note: the native target must export the two interposed methods even
though `kppmods-build` sets `-fvisibility=hidden`; both the class and the
definitions carry `__attribute__((visibility("default")))`, and the CMake
target sets `CXX_VISIBILITY_PRESET default`.

The flags-only `new-navigation` extension was still enabled during the packaged
run, and it did not recreate the three `/var/local` files on boot, so the
file-free result is not an artifact of extension ordering. Real-device
deployment has not been attempted; it still requires explicit user approval.

## Real-device validation (5.20.3, 2026-12-06)

The real Scribe was updated to 5.20.3 and its binaries are byte-identical to
the tested emulator build:

- `KPPMainAppV2` md5 `300c3140699f97113e89fd016b692bd8`
- `libKSDKWeblabManager.so` md5 `37f8ca18ce311a5f5c44f8a5286b4767`

The device already had the Carafe sidebar and both group preconditions
(`ENABLE_KPP_CHROME`, `library_rearch`) enabled. The remaining missing piece was
the task-switcher/swipe-up gesture, owned by the separate `quickstepd` daemon.

### Swipe-up root cause

`quickstepd` reads `/mnt/userstore/home/100/var/local/ENABLE_UX_REFRESH` (the
`/var/local` fallback) **once at daemon startup** and logs:

`UX refresh disabled (... absent, and user-store fallback) — launcher cache capture off`

While that state is cached, every `active-window` log reports `eligible=0`, so
the swipe-up engine never fires. The native KPP task-switcher module can be
fully active (thumbnails, card locks, `TaskSwitcherDataProvider`) while the
gesture stays dead.

Forcing UX refresh with a preload and restarting `quickstepd` **before KPP has
finished building its task switcher** leaves a modal overlay stuck (twice
observed). Forcing the Home `TutorialDataProvider` gates also froze the UI and
was reverted.

Fix: `libkppmods-carafe-qsd.so` is a RAM-only preload that makes the UX-refresh
path appear present. It must be applied only after KPP readiness:

```sh
sh /mnt/us/.eink-sdk/usr/lib/kppmods/extensions/new-navigation-ram/scripts/apply-swipe-up.sh
```

The script waits until the current KPP has been up at least 45 s and recent
logs contain `TaskSwitcherDataProvider`, then stops/starts only `quickstepd`
with the preload. This was confirmed working on the real device (task switcher
and swipe-up-to-close work). No `/var/local` flags and no reboot were used.

### `/var/local` and DB observations

- The first deploy auto-enabled the legacy `new-navigation` extension, which
  wrote `T1` to `ENABLE_KPP_CHROME`, `ENABLE_UX_REFRESH` and
  `KINDLE_FEATURE_1479342`. It was removed from `release.json`, disabled, and
  its own backup restored the baseline: `ENABLE_KPP_CHROME` empty, the other
  two absent. The RAM extension did not write them.
- Enabling the task switcher caused stock code to create zero-byte
  `NavbarDoubleTapTutorialShown`, `SwipeUpTutorialShown` and
  `TaskSwitcherTutorialShown`; these were removed after testing.
- KPP restarts touched several stock DBs (`cc.db`, `ksdk.asset.db`,
  `appreg.db`, `dcm.db`, etc.). Schema version/tables remained readable and the
  app used them successfully (document search indexed 153 entries, no
  malformed/corruption logs). Full `PRAGMA integrity_check` on `cc.db` and
  `ksdk.asset.db` requires the app's ICU collation, which the host sqlite lacks;
  schema reads and live app operations succeeded.
- `ASSET_DB_MIGRATION` is a stock zero-byte flag; `LIBRARY_CONFIG` was
  unchanged.

### Legacy extension fixes on 5.20.3

- `home-quick-notes`: `UCM-QN` moved the branch by two bytes and renumbered
  the feature from 53 to 52; `AddToWorkspace` moved its string load, branch and
  feature offset by two bytes. `gates.h` now accepts both the 5.20.1 and 5.20.3
  layouts. The module reports
  `NotebookTabRearchitecture, UCM-QN and AddToWorkspace defaults enabled`
  with `errors: 0`.
- `browser-downloads`: the 5.20.3 Chromium build ID is
  `31962556c6d1aa1d19700897d648d230c2651af5`, the rejection branch is at
  `0x3e6b8`, and its SHA-256 is
  `183aede2747fc3d2e4ba9f3c54dd39d99d1b8e1d88501b05d927d92e6b381b8e`.
  The browser launches with the native shim mapped.
- Still pending: expose the swipe-up apply step in the Mods UI/self-enable
  (tracked in `TODO.md`), then audit the remaining custom extensions.

Code commits: `kppmods` `10d4139` ("Fix swipe-up with post-ready quickstepd RAM
shim") and `edfccb2` ("Support 5.20.3 browser and notebook gates").

## Reproduce

```sh
# Unpack and compare
~/bin/kindletool.real convert -k update_kindle_scribe_5.20.3.bin
tar -xzf update_kindle_scribe_5.20.3_converted.tar.gz rootfs.img.gz
gzip -dk rootfs.img.gz
debugfs -R 'dump /app/bin/KPPMainAppV2 ./KPPMainAppV2' rootfs.img

# Build
./build-kindlehf.sh --sync-from-windows

# On the device, after normal backup/deploy:
kppmod enable new-navigation
```

If the UI does not change, check that all three files contain `T1` and inspect
`/var/log/messages` for `isCarafeNavigationEnabled`/`Carafe rollout`.

## Rollback

Use **Settings → Mods → New navigation** and switch the toggle off, or run:

```sh
sh /mnt/us/kppmods-navigation-flags.sh disable
```

If kppmods is not running, the same script survives on `/mnt/us`. To remove
the three flags unconditionally (for example if the stock UI misbehaves after
a boot without kppmods):

```sh
sh /mnt/us/kppmods-navigation-flags.sh clear
```

`clear` also deletes `/mnt/us/kppmods-navigation-flags-backup/` so the next
`enable` records the true absent state. The three files are stock weblab
overrides, not boot dependencies; the stock 5.20.3 UI boots with them present.

The normal kppmods deployment backup in `backups/` remains the hardware-level
rollback.

## Home title (blank top bar)

Observed 2026-12-06 on the signed-in Scribe 1 running 5.20.3: the Carafe top bar
shows the sidebar toggle, but no "Home" title. The signed-out emulator does show
"Home", and the old flags-only navigation build also showed it, so this is a
profile-selection issue, not a missing UI or a different weblab.

Evidence from `KPPMainAppV2` (`md5 300c3140699f97113e89fd016b692bd8`):

- `KPPChrome::KPPChromeDataProvider::onKPPChromeConfigAndKPPAppUpdated`
  (`0x13b049c`) forwards the JS payload to
  `applyKPPChromeConfigAndKPPAppConfig` (`0x13afa34`).
- `applyKPPChromeConfigAndKPPAppConfig` reads the V2 title from
  `navBarConfig.title` (key literals at `0x13b0454`/`0x13b0458` and again at
  `0x13b045c`/`0x13b0464`), not from the top-level `title` used by the V1
  `topNavBar` format.
- The Home app payload captured with `quick-tools dump-chrome` contains
  `navBarConfig` (`searchBarHintText`, `buttonsConfig`), `appId: "KPP_HOME"`,
  `contextMenuList` and `appSwitch`, but no `navBarConfig.title`.

An earlier host experiment re-sent the full profile with a top-level
`title: "Home"`, which the V2 parser ignores. The fix is to merge
`navBarConfig.title: "Home"` into every KPP_HOME `configureChrome` call and the
re-sent profile, while keeping the rest of the stock payload.
`kppmods/ui/host/index.js` wraps the native module in `rememberStockChrome` and
the global configure call. A partial Home profile (no `buttonsConfig`) always
forces a full resend even when the payload is byte-identical to the previous
one, because native has already applied the partial and dropped the title.
Commits `da1b198`, `d493f01` and `edf96df`; the local host harness prints
`HOST_TITLE_TEST_OK`.

The native preload also keeps the Carafe flag view in RAM: it forces the
library-rearch weblab and the local-override flag paths, blocks writes to
`/var/local/ENABLE_*`/`KINDLE_FEATURE_*`, and supplies read-only `T1` handles
for the protected flag files. A release build that hid these interposers
failed to restore the title even though the same code compiled manually with
default visibility worked. The CMake target now marks every file interposer
`visibility("default")`; the release `.so` exports `open`, `stat`, `realpath`
and the rest, has no `carafe-ram.log`/`original=` strings, and KPP reports
`errors: 0`.

Validation on the signed-in Scribe 1: Home and Workspace both show their
titles, `/var/local/ENABLE_UX_REFRESH` was still absent at that point (the
final flag design superseded this), and the statusbar reports
`kindle-package-manager:kpm` and `quick-tools:ssh` icons installed.

### Gesture-navigation auto-inject

`new-navigation-ram` now runs `apply-swipe-up.sh` automatically from its UI
hook five seconds after KPP activation. The script is idempotent: it exits if
`quickstepd` already maps `libkppmods-carafe-qsd.so`, takes a `/var/run` lock
otherwise, waits for KPP to be at least 45 seconds old and for
`TaskSwitcherDataProvider` in the recent log, then restarts `quickstepd` with
the RAM-only shim. The manual `apply-swipe-up` action remains as a fallback.

Validated on the real device after a reload: `quickstepd` PID 10526 maps
`libkppmods-carafe-qsd.so` without any manual action; KPP and statusbar report
`errors: 0`; `/var/local/ENABLE_UX_REFRESH` was still absent at that point.
Commit `6f3e0f6`.

The first auto-inject run exposed the bar but not the task switcher:
`show::bar=1 mode=0` with `TaskNavigation connected`, and no task-switcher
gesture. The qsd shim only faked `access`/`stat`, so quickstepd saw the flag
file as present but could not read its `T1` value. `quickstepd-gate.cpp` now
also interposes `open`/`open64` and returns a RAM-backed `T1` file; after
restarting quickstepd the log shows `TaskNavigation connected` and
`TaskSwitcherThumbnail connected` on startup. Commit `8abc237`.

The first value fix still left the task switcher inactive, so the shim now
covers every libc read path quickstepd may use for the flag: `open`,
`open64`, `openat`, `openat64`, `fopen`, `stat64` and `lstat64`, all returning
the same RAM-backed `T1` value. Commit `88e8b10`.

The original working flags-only build wrote `T1` to all three Carafe files
(`ENABLE_KPP_CHROME`, `ENABLE_UX_REFRESH`, `KINDLE_FEATURE_1479342`), while the
RAM-only path only faked `ENABLE_UX_REFRESH`; the other two existed on disk but
were empty. The qsd shim now serves `T1` for all three (plus
`KINDLE_FEATURE_1454098`), matching the working build without writing to
`/var/local`. Commit `e43f68e`.

**Do not put libc file interposers in the KPP preload.** The `open`/`stat`/
`realpath` hooks in `libkppmods-carafe-ram.so` caused KPP to crash whenever a
book was opened. The crash persisted after disabling the extension until KPP
was restarted, and then reproduced as soon as the preload was re-enabled.
Commit `d663dbc` removes every KPP-side file interposer; the preload now only
patches the Carafe gate functions and the library-rearch weblab. The
quickstepd shim is separate and remains the only process allowed to fake the
flag files.

Verification is pending deployment because the device's quick-tools SSH server
(`<kindle-ip>:2222`) stopped accepting connections while the device stayed
pingable. No `/var/local` flag or firmware file was changed for this fix, and
no reboot is required.

### Status-bar port (KPM and SSH)

The new Carafe layout removes the stock **More** menu that hosted the KPM entry.
`kindle-package-manager` now registers a native status-bar item (package icon)
that opens its `footer: false` tab route, and no longer throws when
`KPPViews.KPP_MORE` is absent. `quick-tools` registers a status-bar SSH icon
whose `app://` route mounts a one-shot component, runs the existing
`ssh-toggle` action, and returns to `KPP_HOME`. The icon switches between
`ssh-off`/`ssh-on` when the cached server state changes.

Both extensions stage 64x64 PNGs from their SVG sources with
`packaging/stage.py`; the native GTK statusbar module loads those files through
`org.kppmods.statusbar`. Build and lint pass (`558caca`). Visual verification is
still pending; the emulator was recovered far enough to start the Java
framework (`initctl emit contentpack_font_ready`) but its UI had not reached
`FrameworkStarted` when this note was written.
