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

## Extension

Added `kppmods/extensions/new-navigation/`:

- `main.jsx` — Settings → Mods submenu with a toggle, reload row and status text.
- `scripts/navigation.sh` — backs up, writes `T1`, restores, and schedules
  `kppmod reload`.
- `README.md` — what it changes and how to roll back.

The extension is listed in `kppmods/release.json`. On activation it compares the
persisted `enabled` setting with the files on disk, applies or restores as
needed, then restarts KPP once. A marker at
`/var/local/kppmods/new-navigation/enabled` prevents auto-reload loops.

The three files it writes are:

```text
/var/local/ENABLE_KPP_CHROME
/var/local/ENABLE_UX_REFRESH
/var/local/KINDLE_FEATURE_1479342
```

Each contains exactly `T1`. Existing contents are stored under
`/var/local/kppmods/new-navigation/backup/` and restored by the toggle.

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
sh /var/run/eink-sdk/usr/lib/kppmods/extensions/new-navigation/scripts/navigation.sh disable
```

The normal kppmods deployment backup in `backups/` remains the hardware-level
rollback.
