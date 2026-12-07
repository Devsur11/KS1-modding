# 2026-12-07 — Opt-in 2025 feature toggles in new-navigation

> Superseded by the Scribe Toolkit merge
> (`2026-12-07-scribe-toolkit-merge.md`). The five feature toggles now live in
> the `scribe-toolkit` extension; the older `new-navigation` version is no
> longer packaged.

## Goal

Add the requested 2025 Scribe features to the existing `new-navigation`
extension, with five settings toggles that are **off by default**:

- new notebook templates (`GPCNotebookTemplatePicker`)
- new notebook flow (`CreateNotebookV2`, standalone page management,
  `AnnotationNotebookS`)
- link preview (`LinkPreviewSnippet`)
- AI handwriting (Scribe AI, Notebook Insights, AI templates, RealtimeRefine)
- AI search (CogniSearch, Sherpa, handwriting search, pinned content, library
  indexer)

The user asked to extend the new-navigation patch rather than install a
separate feature extension, and to keep the toggles off until explicitly
enabled.

## Implementation

Files changed in `kppmods/extensions/new-navigation/`:

- `manifest.json` version `1.1.0`; five boolean settings defaulting to false;
  `native`/`modules` entries for `lib/libkppmods-new-navigation-extras.so`.
- `main.jsx` / packaged `main.js`: five toggles on the existing
  Settings → Mods → New navigation page, plus **Apply & Reload UI**. Toggling a
  feature writes the KFT files immediately and marks the page pending; the
  reload applies the native patches.
- `scripts/features.sh`: maps feature keys to stock KFT toggle files under
  `/var/local/kft/field_test_toggles/`, removes only this extension's files on
  disable, and installs `hw_fonts*.f32bin` to `/app/refine/` for AI handwriting
  (source `/mnt/us/`, `mntroot rw`).
- `native/scribe-extras.cpp` + `native/CMakeLists.txt`: a KPP module that reads
  `new-navigation.json` at startup and does nothing when all feature toggles are
  off. When enabled it:
  - patches the FieldTestService constructor so the stock KFT toggle files are
    honored (the 22-byte signature is unique at `0x2879732` on the 5.20.3
    binary);
  - patches the matching provider/feature getters to return true;
  - writes/removes the same KFT files as a fallback;
  - logs to `/var/tmp/new-navigation-extras.log`.

It deliberately does **not** patch the GPC/OG helper, does **not** spoof the
device model, and does **not** expose the Field Test menu.

## Gate evidence (5.20.3 `KPPMainAppV2`, md5 `300c3140…`)

Verified unique getters (address after clearing the Thumb bit):

| Toggle | Symbol | Address |
| --- | --- | --- |
| templates | `NotebookDataProvider::isGPCNotebookTemplatePickerEnabled` | `0x2412c08` |
| new notebooks | `ReaderFeatureFlagsImpl::isStandaloneNotebookPageManagementEnabled` | `0x1c27ed4` |
| link preview | `ReaderFeatureFlagsImpl::isLinkPreviewSnippetEnabled` | `0x1c27c58` |
| AI / AI templates | `NotebookDataProvider::isAIGeneratedNotebookTemplatesEnabled` | `0x2412d78` |
| AI | `ScribeAIDataProvider::isScribeAIFeatureEnabled` | `0x20ff94c` |
| AI | `ScribeAIDataProvider::isNotebookInsightsEnabled` | `0x210527c` |
| AI | `ReaderFeatureFlagsImpl::isScribeAIEnabled` | `0x1c27cdc` |
| AI | `ReaderFeatureFlagsImpl::isRealtimeRefineEnabled` | `0x1c27e64` |
| AI | `NotetakingFeatureManager::isRealtimeRefineEnabled` | `0x18a4e3c` |
| AI search | `ReaderFeatureFlagsImpl::isPinnableContentEnabled` | `0x1c27c3e` |
| AI search | `KPPSearchModule::isHwrSearchBackportEnabled` | `0x21630b4` |
| AI search | `KPPSearchModule::isLibraryIndexerSearchEnabled` | `0x21626f4` |
| AI search | `KPPSearchModule::isLibraryIndexerDataEnabled` | `0x21626fc` |

The module also patches the duplicate search getters in
`NotebookSearchEink`, `KPPChromeDataProvider`, and `WeblabManager`.
`CogniSearch`, `SherpaInBookSearch`, `NativeStoreSearch`, `CreateNotebookV2`
and `AnnotationNotebookS` have no simple getter; they rely on the KFT files.

## Fonts

The 2025 handwriting models were already extracted on this machine:

- `/home/<you>/nav-analysis/s3-root/app/refine/hw_fonts.f32bin`
  (707,870 bytes, SHA-256 `566a4fd7…0ed732e`)
- `/home/<you>/nav-analysis/s3-root/app/refine/hw_fonts_print.f32bin`
  (70,867 bytes, SHA-256 `94120157…c6bf2f`)

Copied to the ignored cache:
`kppmods/.cache/scribe2025ui/refine/`. No firmware download was needed.
They must be uploaded to `/mnt/us/` before the AI
handwriting toggle can install them into `/app/refine/`.

## Validation

- `npx eslint extensions/new-navigation/main.jsx --max-warnings=0` passes.
- `sh -n scripts/features.sh` passes.
- Shell fixture (`kppmods/.cache/scribe2025ui/test-features.sh`) prints
  `FEATURES_FIXTURE_OK`: sync enables the expected KFT files, a second sync
  removes them, and `aiHandwriting` copies both fonts into a temp `/app/refine`.
- kindlehf build succeeds; packaged
  `libkppmods-new-navigation-extras.so` is 23,444 bytes, ELF32 ARM EABI5
  hard-float, max `GLIBC_2.33`, exports `kppmod_init_v2`.
- Packaged manifest has the five false defaults and the native/module entries.

## Device probe (2026-12-07, read-only)

- Kindle Scribe 1, 5.20.3; `/app/bin/KPPMainAppV2` md5
  `300c3140699f97113e89fd016b692bd8`, matching the build.
- `/app/refine` is **absent**; the two handwriting models still need uploading
  to `/mnt/us/` and installing.
- `/var/local/kft/field_test_toggles` exists (`root:javauser`, mode `2775`) but
  is empty.
- The three Carafe flags contain `T1` (2 bytes each).
- Installed `new-navigation` is still 1.0.0 with no native module;
  `new-navigation.json` is `{"enabled":true}`. `home-quick-notes` 1.2.1 is
  active. `kppmod status` reports `runtime.qwelab`, native `errors: 0`, and
  only the host + home-quick-notes preloads.
- Aggregate DB counts: `ksdk.asset.db` has `NOTEBOOK` 2 and `QUICK_NOTES` 1;
  `ksdk.content.db` still has `STANDALONE_NOTEBOOK` 10 and `FOLDER` 1.
- Logs show `ScribeAINativeModule constructor called`,
  `KPPREADER_STANDALONE_NOTEBOOK enabled`, `ScribeAIDataProvider:INFO`,
  `isScribeAIWeblabEnabled = 1` for QNA, `OG device: false`, and
  `isNotebookInsightsEnabled --> enableNotebookInsights = false`.
  `FieldTestManager: ERROR Feature does not exist` repeats, and
  `KFT OpenBookCacheTriggerMigration is OFF`; no feature toggle files exist.

Implication: the KFT directory is ready, the Scribe AI module is present, and
the device already reports non-OG for the AI network path. The new build is not
deployed yet; fonts are not installed.

## Deployed (2026-12-07 15:01)

- Deployment succeeded with automatic PC backup
  `backups/kindle-backup-20261207-150116.tgz` and device-side
  `/mnt/us/.eink-sdk-backup-20261207-150116`.
- `new-navigation` is now **1.1.0**; the runtime lists the
  `new-navigation.scribe-extras` plugin and its preload.
- `kppmod status` native entries show
  `Scribe 2025 feature toggles off; no patches` and `errors: 0`.
- All five settings are present and false:
  `notebookTemplates`, `newNotebooks`, `linkPreview`, `aiHandwriting`,
  `aiSearch`.
- Fonts uploaded to plain `/mnt/us/hw_fonts.f32bin` and
  `/mnt/us/hw_fonts_print.f32bin` (707,870 and 70,867 bytes).
- `/var/local/kft/field_test_toggles` is empty; `/app/refine` is still absent
  because the AI toggle has not been enabled.
- No feature toggle was enabled during deployment.

## Not yet verified

- The settings page has not been interactively opened/verified yet.
- No feature toggle has been enabled, so none of the five feature paths has
  been exercised.
- KFT enable patch and getter patches have not executed on the device.
- Whether `GPCNotebookTemplatePicker`, `CreateNotebookV2`, and the AI/search
  UIs appear without a GPC identity spoof is unknown until tested.
- AI search is server-backed (CogniSearch/Sherpa datamate); online/account
  limits are expected.
- AI handwriting still needs the fonts at `/app/refine/`; the toggle reports a
  warning if they are missing.

## Next steps

1. Probe and deployment done (above).
2. Ask for explicit permission before each feature toggle is enabled. Enable one
   toggle at a time, press Apply & Reload UI, and inspect the screen before
   enabling the next. Start with templates/new notebooks, then link preview,
   then AI handwriting, then AI search.
4. Roll back by switching the toggle off and applying; the KFT files and
   in-memory patches are removed. The fonts remain in `/app/refine/`.

## Cleanup status

Fonts are preserved. The following WSL paths are redundant and total about
12.3 GB. The sandbox hard-blocked the combined `rm -rf` twice instead of
prompting, so these need to be run by the user (or the sandbox rule relaxed):

```sh
# Confirm first; these are stale extracts/caches.
rm -rf /home/<you>/nav-analysis        # 7.3G; fonts already copied
rm -rf /home/<you>/work/fw             # 2.5G; old 2021 firmware extract
rm -rf /home/<you>/quick-notes-reference  # 1.4G; original rootfs is on C:
rm -rf /home/<you>/kppmods/.cache      # 1.1G; regenerable build cache
```

`C:\Users\<you>\Desktop\for kindle\rootfs.img.gz` still exists, so the
quick-notes reference image is reproducible. Deleting inside WSL does not
immediately shrink the Windows VHD; reclaiming host space needs
`wsl --shutdown` plus `Optimize-VHD` (maintenance only, kills WSL jobs).
