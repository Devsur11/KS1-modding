# 2026-12-07 — Scribe2025UI plugin vs workspace new navigation

## Goal

Compare `timi2506/Scribe2025UI` with the workspace Carafe/new-navigation work,
and answer two questions:

1. How are notebooks affected by the migration?
2. Which feature groups does the plugin unlock that the workspace stack does
   not (documentation treated as clues, code checked where possible)?

No device writes were made. All checks used the local cached 5.20.3
`KPPMainAppV2` and the plugin source from GitHub.

## Sources

- Plugin: `https://github.com/timi2506/Scribe2025UI`, `main` at
  `b142d550aaebb4ff1d3ed8923533d79b4c829502` (2026-12-04), extension version
  `2.0.0-r26`.
- Plugin files inspected: `extensions/scribe-2025-features/manifest.json`,
  `main.js`, `native/scribe2025.cpp`,
  `scribe-2025-mod-ready/install-on-kindle.sh`,
  `scribe-2025-mod-ready/scribe-2025-features/lib/libkppmods-scribe-2025-features.so`.
- Workspace: `kppmods/extensions/new-navigation`,
  `new-navigation-ram`, `home-quick-notes`, `ui/host` title fix, statusbar and
  quick-settings Carafe ports; knowledge notes
  `2026-12-06-new-navigation.md`, `2026-11-11-home-quick-notes.md`.
- Firmware: `kppmods/.cache/nav/KPPMainAppV2`, md5
  `300c3140699f97113e89fd016b692bd8` (same as the note's 5.20.3 device binary).
- Reproducible helpers saved in `kppmods/.cache/scribe2025ui/`
  (`check_sigs.py`, `check_syms.py`; `.cache/` is git-ignored).

## Verified facts about the plugin on our 5.20.3 binary

### Binary patches

The plugin's in-memory `patchThumbBytes` signatures were scanned against the
executable PT_LOAD segment(s), two-byte stepped, exactly as the plugin does.
All matched uniquely except the notebook-migration signature, which matches the
wrong function (see below).

| Patch | Result on `300c3140…` |
| --- | --- |
| `patchGpcHelper` | unique at `0x2877272`, push `0xb537` check passes |
| `patchKftEnable` | unique at `0x2879732`, `0x2300` check passes |
| `patchNotebookTabRearch` 5.20.3 | unique at `0x287abc2`, `0xb910` |
| `patchLibraryRearch` 5.20.3 | unique at `0x287bf6a`, `0xb9a8` |
| PDF `isBlankPageEnabled` 5.20.3 | unique at `0x18a5240` |
| PDF toolbar 5.20.3 | unique at `0x1b7cd60` |
| PDF `isMultiModalYJOPEnabled` 5.20.3 | unique at `0x18a5226` |
| `patchRealtimeRefineMarketplace` 5.20.3 | unique at `0x18a4f28` |
| `patchNotebooksMetadataMigration` | unique at `0x286a3d8` → **`IsNotebooksMetadataMigrationValidationEnabled` (0x3e)**, not `IsNotebooksMetadataMigrationEnabled` (0x3d at `0x286a3ac`) |

### The preload provider wrappers are probably inert on this build

All 42 mangled provider methods exported by `scribe2025.cpp` are already
`GLOBAL DEFAULT FUNC` definitions in `KPPMainAppV2`'s own dynamic symbol table
(for example `_ZN9KPPChrome21KPPChromeDataProvider5isGPCEv` at `0x13ab419`,
size 144; `readelf -sW` shows `GLOBAL DEFAULT 14`). A preload cannot displace a
definition in the main executable for the executable's internal calls. The
plugin's effective path on 5.20.3 is therefore its **code patches**, **KFT
feature files/status**, and **JS predicate overrides**, not the exported
wrapper functions.

### The JS weblab hooks also do not match the 5.20.3 module names

The plugin hooks `NativeModules.Weblab`, `KPPWeblab`, and `WeblabDataProvider`.
The decompiled 5.20.3 bundle (`kppmods/.cache/carafe/decompiled/KPPMainApp-5203.js`)
uses `KPPWeblabProvider`: 10 references to `.KPPWeblabProvider`, and zero to
`.Weblab`, `.KPPWeblab`, or `.WeblabDataProvider`. So `installWeblabHooks()`
attaches to nothing on this firmware. The provider modules the plugin's
`truePredicates` use do exist (`KPPExportDataProvider`,
`CloudDriveDataProvider`, `ScribeAIDataProvider`, `KPPChromeDataProvider`,
`QuickSettingsDataProvider`, `LaunchpadDataProvider`,
`KPPFieldTestDataProvider`, `NotebookDataProvider`).

### Prebuilt library

`libkppmods-scribe-2025-features.so` is 35,256 bytes, ELF32 ARM EABI5
hard-float, no `DT_NEEDED` entries and no `GLIBC_*` version references. It
exports `kppmod_init_v2` and the wrapper symbols. It is a freestanding build;
the wrapper symbols are the same ones already defined by the executable.

## Design comparison

| Aspect | Workspace new navigation | Scribe2025UI |
| --- | --- | --- |
| Scope | Carafe navigation only, plus local UI integration | 13 feature groups (cloud, AI, canvas, stylus, search, Alexa, notebook/library rearch, nav) |
| Switch | Real `/var/local` weblab files containing `T1` | Empty `/var/local/ENABLE_*` files + KFT toggle files + code patches |
| Device identity | Not changed | `FeatureChecker` GPC/OG helper patched true; JS predicates forced to GPC |
| KFT | Not used; deliberately avoids global enrollment | Enables KFT, enrolls device, writes `/var/local/kft/field_test_toggles/*` |
| Native mechanism | Symbol-name gate discovery in KPP memory; fails closed | Hard-coded signature patches + provider wrappers (likely inert) + KFT |
| Weblab override | Interposes `libKSDKWeblabManager.so` `WeblabClient` for one account weblab | JS hooks aimed at wrong 5.20.3 module names |
| Task switcher | `quickstepd` RAM shim applied only after KPP is ready, with lock/retries | Touches empty `ENABLE_UX_REFRESH` and restarts `quickstepd` immediately |
| Rootfs writes | None; only `/var/local` flags + `/mnt/us` backup | Copies `hw_fonts*.f32bin` to `/app/refine/` and Alexa SVGs to `/app/.../KPPUISetting` |
| Backup / rollback | Flag backup with vfat-safe `.meta` sidecars; standalone `clear`; disable-to-stock verified | No flag/db backup; disable unlinks flags/toggles; no DB rollback |
| Firmware | 5.20.3 only for Carafe | Claims 5.20.2 and 5.20.3 |
| Carafe UI integration | Home title fix, KPM sidebar entry, SSH/Reload quick settings, statusbar icons | None; exposes no equivalent for the removed More menu |

## TODO1 — notebook impact

### What the workspace stack currently does

- `new-navigation` alone writes only the three Carafe flags and reloads KPP. It
  does not touch notebook files or databases.
- `new-navigation-ram` discovers and patches the two
  `FeatureUtils::IsNotebooksRearchitectureEnabled` gates as part of its
  library-rearch gate set (README: "both `FeatureUtils` library/notebooks
  rearchitecture gates"). So enabling the Carafe RAM patch also turns on
  notebook rearchitecture in KPP memory.
- `home-quick-notes` 1.1.0+ independently flips the compiled default for
  `NotebookTabRearchitecture` (0x0b) and `UCM-QN` at startup. It deliberately
  does **not** invoke migration.
- Observed data state from `2026-11-11-home-quick-notes.md`: `ksdk.asset.db`
  has only library types; `ksdk.content.db` has 9 `STANDALONE_NOTEBOOK` rows,
  1 folder and 1 root row. `ksdk.asset.db` has no notebook/Quick Notes rows.
- Consequence: the notebook UI is asset-backed, but the 9 legacy notebooks
  still live only in `content.db`. Without migration they may not appear in the
  new notebook list. No deletion or corruption was observed. The user had
  already said the notebooks are imported into another plugin and loss of
  legacy visibility is not a blocker.

### What the plugin does

- It enables `NotebookTabRearchitecture` (0x0b), `UCM-QN`, `CreateNotebookV2`
  (0x85/0x87), the GPC notebook template picker (0x3d/0x3c), and notebook
  metadata sync weblab `KINDLE_EINK_NOTEBOOK_METADATA_SYNC_1418293`.
- Its `patchNotebooksMetadataMigration` is named/commented as enabling
  `FeatureUtils::IsNotebooksMetadataMigrationEnabled`, but on our 5.20.3
  binary the 24-byte signature (`40 68 3e 21 …`) matches
  `IsNotebooksMetadataMigrationValidationEnabled` (0x3e), one byte away from
  the migration gate (`40 68 3d 21 …`, 0x3d). `ShouldAttemptNotebooksMetadataMigration`
  is `slot0() && !slot4()` (enabled and not already complete); validation is a
  downstream check, so flipping 0x3e does not by itself prove migration runs.
- The plugin's weblab for migration (`NOTEBOOKS_CONTENT_DB_METADATA_MIGRATION_1477092`)
  is applied only through the JS weblab hooks, which do not match
  `KPPWeblabProvider` on 5.20.3.
- Plausible side path: `patchGpcHelper` makes the device look GPC to
  `FeatureChecker`, so GPC-default feature entries could flip, including the
  migration gate. That is broad and unverified. Do not assume the plugin's
  migration patch is a controlled migration switch.
- If migration does run: `NotebooksMetadataMigrationHandler` copies legacy
  `content.db` notebooks/folders into `asset.db` and validates row counts,
  orphaned nodes, attributes, ordering, folder graphs and disk space. It is a
  one-way data change; the plugin does not back up either database.

### Practical conclusion

- Today the workspace state is "asset-backed notebook UI without migration":
  legacy notebooks may disappear from the visible list.
- The plugin claims to fix that, but on 5.20.3 its explicit patch targets the
  validation gate, not the migration gate. Migration may occur only as a side
  effect of the GPC helper patch, which is unverified.
- If preserving legacy notebooks matters, test deliberately: stop KPP, copy
  `ksdk.content.db*` and `ksdk.asset.db*` aside, patch/verify
  `IsNotebooksMetadataMigrationEnabled` (0x3d) or the migration weblab, restart,
  check the migration logs and row counts, and open one legacy notebook. If it
  fails, restore the DB copies and leave notebook rearchitecture off.
- If legacy notebooks are already imported elsewhere (current user position),
  no action is needed; just document that the new notebook UI may show an empty
  or partial list.

## TODO2 — plugin feature inventory (clues + code check)

The plugin's `manifest.json` has one master switch plus these groups. Defaults
are in parentheses. "Overlap" means the workspace already enables something
similar; it does not mean the implementations are equivalent.

| Group (default) | What the plugin claims to enable | Effective gates / patches on 5.20.3 | Overlap with workspace |
| --- | --- | --- | --- |
| `cloudDrive` (on) | Google Drive, OneDrive, OneNote, Outlook, Kindle Planner, Shadow Drive, Favorites, filters, Asset Picker search, Add to Workspace, Cloud Drive Workspace ingress | Features 0x11/0x21/0x28/0x5e/0x64/0x76/0x77/0x84/0x9a; 8 weblabs; 9 KFT toggle files; JS `DeviceFeatureDataProvider`/`CloudDriveDataProvider` predicates | AddToWorkspace only (home-quick-notes 1.2.0, verified folder create/add/move); no cloud providers |
| `scribeAI` (on) | Scribe AI writing/summarization, Notebook Insights Q&A, AI image generation, AI templates, real-time Auto-refine handwriting | 0x0f/0x52/0x86; 6 weblabs; 3 KFT files; `getDynamicConfigValue` + LIPC `enable.notebook.insights`; 5.20.3 non-US RealtimeRefine patch; requires `/app/refine/hw_fonts*.f32bin` | None |
| `carafeUI` (on) | Carafe sidebar, GPC template picker, Launchpad, KPP Chrome, CreateNotebookV2, PDOC thumbnails, UCM-QN, LibraryGenres, font-size tiers, link preview, open dictionary from infocard, swipe-up and task switcher | 15 feature IDs (0x16/0x1d/0x1e/0x27/0x30/0x34/0x3c/0x62/0x66/0x7a/0x83/0x87/0x8e/0x9f/0xa3); 5 weblabs; 17 KFT files; GPC helper patch; 4 empty `ENABLE_*` flags; JS GPC predicates | Sidebar + task switcher + swipe-up yes (different mechanism); Launchpad/UCM-QN partial via home-quick-notes; rest no |
| `activeCanvas` (on) | On-image writing, handwritten sticky notes, structured annotations, margin expansion, YJOP blank page, Smart Zoom | 0x22/0x74/0x8d/0x8f/0x90/0xa8; 5 weblabs; PDF native patches; 5 KFT files | None |
| `pdfBlankPageFixes` (on) | YJOP PDF blank-page swipe-back fix; disables MultiModalYJOP | `isBlankPageEnabled` / toolbar patches; `isMultiModalYJOPEnabled` false (0x87/0x8a); conditional feature status | None |
| `stylusShapes` (on) | Auto-refine shapes, line-angle guides, Lasso CAB V2, Outlines, page colors, cloud/new shapes, premium shapes | 0x20/0x2a/0x2b/0x42/0x5c/0x63/0x8b/0x92; 7 weblabs; 8 KFT files | None |
| `cogniSearch` (on) | CogniSearch, Sherpa in-book search, HWR search backport, Native Store Search, Pinned Content, library indexer | 0x3a/0x69/0x6a/0x6b/0x6c/0x6d/0x79; 7 weblabs; 7 KFT files | None |
| `alexaShare` (on) | Send/Share to Alexa+/Assistant for PDOCs and notebooks | 0x5a/0x5b/0x9d; 4 weblabs; 6 KFT files; Alexa SVG assets | None |
| `kftMenu` (off) | Kindle Field Test debug menu | KFT provider predicates; KFT enrollment | Deliberately avoided |
| `notebookTabRearch` (on) | Notebook tab rearchitecture, metadata migration, notebook sync | 0x0b; 2 weblabs; intended migration patch (actually 0x3e validation); KFT file | Rearchitecture yes (home-quick-notes + nav RAM); migration not proven |
| `libraryRearchIgnite` (on) | Library rearchitecture / Ignite | 0x48/0x49; 3 weblabs; FeatureConfig patch; `LIBRARY_REARCH_READY` | Yes (nav RAM gates + weblab interposition) |
| `workspaceFastSync` (off) | Workspace Migration to FastSync (experimental) | 0x4a/0x4b; 3 weblabs; KFT file | No (workspace note warns against it) |
| `libraryFastSync` (off) | Library FastSync Ereader (experimental) | 0x4c/0x4d; KFT file | No |

Also plugin-only operational features:

- Per-feature Settings page under `mod-manager:mods`, master switch, explicit
  **Apply & Reload UI** action.
- Copies handwriting refine models into `/app/refine/` and Alexa SVGs into
  `/app/KPPMainApp/res/KPPUISetting/` (`mntroot rw`; OTA reflash removes them).
- Enables global KFT enrollment and per-feature toggle files.
- Claims 5.20.2 and 5.20.3 support; the workspace Carafe work is 5.20.3-specific.

## Decision notes (not a recommendation to adopt)

- If only navigation is wanted, keep the workspace stack. It is narrower,
  backed up, and verified to restore the stock UI.
- If legacy notebooks must remain visible, port the **0x3d migration gate** (or
  the migration weblab) as a separate, backed-up experiment. Do not rely on the
  plugin's mislabeled 0x3e patch.
- If specific Carafe sub-features are wanted (template picker, CreateNotebookV2,
  large font tiers, link preview, dictionary from infocard), enable their
  individual feature IDs and test them without the global GPC helper patch.
- Avoid adopting the plugin wholesale: it auto-enables 11 groups on first
  start, globally enrolls KFT, patches GPC defaults, writes empty flags, copies
  rootfs assets, restarts `quickstepd` immediately, and keeps no DB/flag
  backup. The blast radius is much larger than navigation.
- Cloud/AI/Alexa are not local-only. Expect account, marketplace, entitlement
  and hardware dependencies (the plugin itself says offline dictation is
  unsupported on 2022/2024 Scribes).

## Reproduce

```sh
# Signature check (plugin signatures against the cached 5.20.3 binary)
wsl -e bash -lc 'python3 /mnt/c/Users/<you>/Desktop/kindle-modding/kppmods/.cache/scribe2025ui/check_sigs.py'

# Provider-symbol check: 42/42 are defined in KPPMainAppV2, not imported
wsl -e bash -lc 'python3 /mnt/c/Users/<you>/Desktop/kindle-modding/kppmods/.cache/scribe2025ui/check_syms.py'

# JS module-name check
rg -c '\.KPPWeblabProvider' kppmods/.cache/carafe/decompiled/KPPMainApp-5203.js
rg -c '\.WeblabDataProvider|\.KPPWeblab\b|\.Weblab\b' kppmods/.cache/carafe/decompiled/KPPMainApp-5203.js
```

## Limits

- The plugin was not installed or executed; results are source + offline binary
  analysis.
- Whether the GPC helper patch flips the notebook migration gate as a side
  effect was not proven.
- JS predicate overrides were confirmed to target existing module names, but
  each method was not executed.
- Migration writes were not tested. Do not claim deletion/corruption; only
  possible invisibility of legacy notebooks is established.
- The plugin's prebuilt `.so` was not loaded on the device.
