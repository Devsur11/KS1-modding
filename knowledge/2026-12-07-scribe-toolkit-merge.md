# 2026-12-07 — Merge upgrader, pen keyboard and new navigation into Scribe Toolkit

## Goal

Replace four separate extensions with one normal-named extension and a single
settings page:

- `home-quick-notes` (the upgrader)
- `stylus-keyboard` (pen keyboard)
- `new-navigation`
- `new-navigation-ram`

New extension: **`scribe-toolkit`**, title **Scribe Toolkit**, version 2.0.0.

## Options and defaults

All options are toggles under **Settings → Mods → Scribe Toolkit**:

| Key | Default | Behavior |
| --- | --- | --- |
| `navigation` | true | Carafe flags, library-rearch RAM gates and the post-ready quickstepd shim |
| `quickNotes` | true | Home LaunchPad / Quick notes plus NotebookTabRearchitecture and UCM-QN |
| `workspaceFolders` | true | AddToWorkspace default |
| `penKeyboard` | true | `kb` preload exposing the canvas keyboard |
| `hideRecentlyAddedClose` | true | Removes the Recently added widget's close button |
| `hideHomeAds` | true | Home recommendation/promotion card filter |
| `hideKindlePlus` | true | Kindle+ / Kindle Unlimited campaign filter |
| `notebookTemplates` | false | `GPCNotebookTemplatePicker` |
| `newNotebooks` | false | `CreateNotebookV2`, standalone page management, `AnnotationNotebookS` |
| `linkPreview` | false | `LinkPreviewSnippet` |
| `aiHandwriting` | false | Scribe AI / Notebook Insights / AI templates / RealtimeRefine |
| `aiSearch` | false | CogniSearch, Sherpa, handwriting search, pinned content, indexer |

Existing behavior stays on by default; the 2026 features stay off.

## Structure

`kppmods/extensions/scribe-toolkit/`:

- `manifest.json` — one ID, one settings page, native libs for `kppmainapp`
  and `kb`, plus the three KPP modules.
- `main.jsx` — nine toggles, Apply & Reload UI, Quick notes JS patch, Carafe
  flag reconciliation, settings mirror writer, quickstepd shim auto-apply.
- `native/settings.h` — shared reader for the flat mirror
  `/mnt/us/scribe-toolkit-settings.json`.
- `native/quick-notes.cpp` + `gates.h` — patches notebook/UCM-QN only when
  `quickNotes`, AddToWorkspace only when `workspaceFolders`.
- `native/carafe-ram.cpp` — patches only when `navigation`; notebook gates are
  included only when `quickNotes` is also on.
- `native/stylus-keyboard.cpp` — answers the canvas treatment only when
  `penKeyboard` is on.
- `native/scribe-extras.cpp` - feature getters/KFT files for the five 2026
  toggles; reads the shared mirror.
- `native/quickstepd-gate.cpp` — the UX-refresh shim, started only by
  `scripts/apply-swipe-up.sh`.
- `scripts/settings.sh` — writes the flat settings mirror (12 options).
- `home-ads.js` + `home-ads-filter.js`, `kindle-plus.js` +
  `kindle-plus-filter.js`, `recently-added.js` — the merged Home cleanup
  filters, applied only when their setting is on.
- `workplace-tab` was removed from `release.json` and deleted; the three
  merged extensions (`hide-home-ads`, `hide-kindle-plus`,
  `hide-recently-added-close`) were also deleted from the source tree.
- `scripts/navigation.sh` — Carafe flags/backup/recovery, renamed messages.
- `scripts/features.sh` — KFT files and `/mnt/us` font install.
- `scripts/apply-swipe-up.sh` — post-ready quickstepd restart with the new
  `libkppmods-scribe-toolkit-carafe-qsd.so`.
- `scripts/toolkit.sh` — restart `kb` / `quickstepd`.

## Packaging changes

- `release.json` removes `home-quick-notes`, `stylus-keyboard`,
  `new-navigation`, `new-navigation-ram`; adds `scribe-toolkit`.
- `hide-recently-added-close` now needs `scribe-toolkit`.
- The old extension directories remain on disk but are no longer packaged.
  A clean build was used because `cmake --install` does not remove stale
  extension directories from `dist`.
- The new extension writes `/mnt/us/scribe-toolkit-settings.json` for the
  native readers. This avoids depending on the runtime config format and lets
  the `kb` process read the same values.

## Validation

- `npx eslint extensions/scribe-toolkit/main.jsx --max-warnings=0` passes.
- `sh -n` passes for all five scripts.
- Settings mirror fixture prints `SETTINGS_FIXTURE_OK`.
- Clean kindlehf build passes.
- Packaged payload contains only `scribe-toolkit` (no old extension dirs).
- All five libs are ELF32 ARM EABI5; the three KPP modules export
  `kppmod_init_v2`.
- `hide-recently-added-close` manifest in the payload needs `scribe-toolkit`.
- `scribe-toolkit` main.js contains the new option keys and title.

## Deployed (2026-12-07 15:28)

- Deployment succeeded with backup
  `backups/kindle-backup-20261207-152828.tgz` and device-side
  `/mnt/us/.eink-sdk-backup-20261207-152828`.
- Runtime `runtime.IYTT9Y` contains only `scribe-toolkit`; the old
  `home-quick-notes`, `stylus-keyboard`, `new-navigation` and
  `new-navigation-ram` package entries and extension directories are gone.
- `hide-recently-added-close` is present and now needs `scribe-toolkit`.
- `kppmod status` shows `scribe-toolkit` 2.0.0 with all three KPP plugins,
  preloads for `kppmainapp` and `kb`, and `errors: 0`.
- Native logs:
  - `Scribe Toolkit: Home Quick notes and Workspace defaults enabled`
  - `Carafe library-rearch gates patched in KPP memory`
  - `Scribe Toolkit 2026 features off; no patches`
- `/mnt/us/scribe-toolkit-settings.json` exists with
  `navigation/quickNotes/workspaceFolders/penKeyboard: true` and the five 2026
  features `false`. The three Home cleanup toggles were added after this
  deployment; the next build writes them too.
- The three Carafe flags still contain `T1`.
- `quickstepd` (pid 11010) maps
  `libkppmods-scribe-toolkit-carafe-qsd.so`.
- `kb` (pid 7586) maps
  `libkppmods-scribe-toolkit-stylus-keyboard.so`.
- The nine toggle settings page has not been interactively opened yet; the
  runtime settings and native behavior are verified.

## Home blockers build and deploy (2026-12-07 15:35–15:46)

- `hide-home-ads`, `hide-kindle-plus` and `hide-recently-added-close` were
  merged into the toolkit as JavaScript filters:
  `home-ads.js` + `home-ads-filter.js`, `kindle-plus.js` +
  `kindle-plus-filter.js`, and `recently-added.js`.
- `settings.sh` now writes 12 options; the new keys default to `true` so the
  previous Home behavior is preserved.
- `workplace-tab` was removed from `release.json` and deleted, along with the
  three merged extension directories.
- A clean kindlehf build passes. The packaged payload contains only
  `scribe-toolkit` and includes the five new JS filter files.
- Deployed at 15:46 as build `20261207-154604`, runtime `runtime.tv4Fm1`,
  backup `backups/kindle-backup-20261207-154604.tgz`.
- The device runtime lists only `scribe-toolkit` for these features; native
  errors 0; `2026 features off`; `kb` and `quickstepd` still map the toolkit
  preloads.

### Bug found and fixed: `$10`/`$11`/`$12`

The first 12-argument `settings.sh` used `"$10" "$11" "$12"`. POSIX shell parsed
these as `$1` followed by `0`/`1`/`2`, producing
`"linkPreview":true0,"aiHandwriting":true1,"aiSearch":true2`. The native parser
accepts a `true` prefix, so a restart would have enabled those features despite
the UI showing them off.

Fix: use `"${10}" "${11}" "${12}"`. The fixture now checks the last three
values. Before the redeploy, the correct flat mirror was written to
`/mnt/us/scribe-toolkit-settings.json` so the next KPP start stayed safe. The
redeployed build carries the fixed script and the mirror is valid.

## 32-toggle expansion (2026-12-07 16:18)

Added a toggle for every remaining gap item:

- Alexa: send docs, send notebooks, share, Alexa SVG assets
- Carafe extras: Browse by widget, PDOC thumbnails, library genres, large font
  tiers, dictionary from infocard
- AI: Notebook Insights separated from AI handwriting
- Weblab overrides: AI, search, cloud, Carafe, FastSync
- Compatibility/experiments: GPC identity, Field Test menu, Workspace FastSync,
  Library FastSync
- Notebook migration: dedicated toggle patching both
  `FeatureUtils::IsNotebooksMetadataMigrationEnabled` (`0x286a3ac`) and the
  validation gate (`0x286a3d8`). Default off, one-way data change.

Native additions: Alexa KFT/getters, `getPdocCoversEnabled`,
`ENABLE_LIBRARY_GENRES`, Field Test getters, GPC helper + GPC/OG getters,
Notebook Insights `getDynamicConfigValue`/`LIPC` interposers, and the five
weblab groups in `carafe-ram`.

`settings.sh` now takes a JSON payload instead of positional booleans, which
removes the `$10` class of bug. All native readers still use the same flat
mirror.

Deployed at 16:18 as build `20261207-161851`, runtime `runtime.OycK5b`, backup
`backups/kindle-backup-20261207-161851.tgz`. Native errors 0. Settings mirror
has 32 keys; `notebookMigration`, GPC identity, FastSync, weblabs and all new
features default false. Alexa SVGs uploaded to `/mnt/us/Alexa_*.svg`. The
migration toggle was left off, so the legacy notebooks were not migrated.

## Remaining checks

- Open **Settings → Mods → Scribe Toolkit** and confirm the 32 toggles and
  Apply & Reload UI render.
- Visually confirm the Home blockers still work.
- If notebook migration is wanted, back up `ksdk.content.db*` and
  `ksdk.asset.db*`, enable the toggle, apply, and inspect aggregate counts and
  notebook visibility.
