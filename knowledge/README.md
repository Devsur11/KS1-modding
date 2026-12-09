# Kindle modding knowledge

This is the designated folder for durable engineering notes in this workspace.
Read relevant notes before repeating an investigation. Update them as new
evidence changes a diagnosis or a fix is verified.

## Index

- [2026-12-09: Carafe Quick Settings buttons inert](2026-12-09-carafe-quick-settings-buttons.md)
  — SSH and Reload UI rendered but never received taps because the adapter used
  RN Pressable; stock Carafe rows use the native KPPButton class (module 476).
  Resolves `kppButton` by signature, uses it for both controls, extends the
  press regression, and records the pending device deploy plus the broken
  emulator base-image chain.

- [2026-12-08: Public-release preparation](2026-12-08-public-release-prep.md)
  — MIT license, third-party notices, brick disclaimer, App Launcher enabled in
  the fresh-install set, KPM/sqlite treated as jailbreak-provided, and Git
  history rewritten to purge local data.

- [2026-12-08: Fresh-install enabled extension set](2026-12-08-fresh-install-defaults.md)
  — fixed repository default: Scribe Toolkit, Kindle Package Manager, Kindle
  Tools and Browser Unlocked on; the other optional extensions off, with
  `ui-host`/`mod-manager` required. No env variable or CLI switch is exposed.

- [2026-12-08: Documentation restructure from reader feedback](2026-12-08-docs-restructure.md)
  — reordered setup (clone inside WSL before dependencies), moved the device
  check and backup, split offline/local feeds, added first-build/rebuild
  commands, a developer page, README quick start, exact rollback and
  return-to-stock steps, and success checks.

- [2026-12-08: Supported firmware is 5.20.3 only](2026-12-08-supported-firmware-5.20.3.md)
  — the workspace now states 5.20.3 as the only supported firmware; README,
  AGENTS, prerequisites, build examples and firmware-match wording were
  corrected. Historical notes keep older versions as evidence, not support.

- [2026-12-08: Central `.env` configuration, no hard-coded SSH data](2026-12-08-env-configuration.md)
  — all device/build/emulator settings moved to a gitignored `.env` with a
  committed `.env.example`; shell loader and PowerShell parser share it,
  `--emulator` uses `EMU_*`, and docs no longer contain a concrete Kindle
  address, port, user or key. Records the parser rules, the missing-host error,
  the tool-policy block on creating `.env`, and the validation.

- [2026-12-07: Repository reorganisation, submodules and complete docs](2026-12-07-repo-submodules-and-docs.md)
  — turned the flat workspace into a documented repository: `kppmods`,
  `eink-opkg-beta`, `react-kindle` and `eink-emulator` are submodules; scripts
  moved under `scripts/{windows,build,device,emulator,lib,tools}`; `README.md`
  plus `docs/01..10` cover the whole chain. Records the kppmods fork step
  (58 commits on `feature/carafe-quick-settings` were pushed to
  `Devsur11/kppmods`, then fast-forwarded to `main` and consolidated to one
  branch), the stale `dist` warning, and the fact that only
  `release.json` extensions are built (`epub` is separate,
  `navigation-labels` is empty).

- [2026-12-07: Scribe notebook storage, legacy vs asset DB](2026-12-07-scribe-notebook-db.md)
  — the notebook **file** format did not change: still one fingerprint-wrapped
  KDF `nbk` (SQLite + Ion, `db.schema` 1) per notebook in
  `/mnt/us/.notebooks/<id>/`, with `thumbnails/`, `page_cache/` and
  `actions.log`. The catalog did: notebooks were only in
  `/var/local/ksdk.content.db` (`Nodes.node_type` + `NodeRelations`,
  `user_version` 0) and are now also in `/var/local/ksdk.asset.db`
  (`Nodes.TYPE`, 49 columns, `Folders`/`Tags`, `user_version` 45) alongside
  books, i.e. one asset repository replacing `cc.db` + `ksdk.content.db`.
  Records the column/JSON field mapping, the live double write, the
  un-backfilled legacy rows and the duplicated `<user-folder> (1)` folder, and why
  a downgrade keeps every notebook but loses asset-only data (and Quick notes).

- [2026-12-07: Carafe quick settings and KPM sidebar](2026-12-07-carafe-quick-settings.md)
  — Carafe quick-settings toggles/shortcuts, the KPM manager entry, and the
  sidebar fix: the expanded rail uses a separate nav tree with no `nav-group`,
  and the shell hides/does not inset views unless `isNavRailTab()` is true.
  KPM 1.3.0 injects into both trees and patches the `carafeViewHost` predicate
  (module 2859). Records why 1.2.0 only appeared collapsed and why the page
  covered the rail.

- [2026-12-07: Merge upgrader, pen keyboard and new navigation](2026-12-07-scribe-toolkit-merge.md)
  — consolidated `home-quick-notes`, `stylus-keyboard`, `new-navigation` and
  `new-navigation-ram` into one **Scribe Toolkit** (ID `scribe-toolkit`, v2.0.0)
  with twelve off/on option toggles (including Recently added x, Home ads and
  Kindle+ filters). Native libs read a flat
  `/mnt/us/scribe-toolkit-settings.json` mirror; Carafe, Quick notes,
  Workspace, stylus keyboard and the five 2026 features are independently
  gated. Deployed 2026-12-07 16:18 as a 32-toggle build covering Alexa,
  Carafe extras, Notebook Insights, Field Test, FastSync, GPC identity, weblab
  groups and a dedicated notebook-migration toggle (off). `workplace-tab` and
  the three merged blocker extensions are deleted. The settings writer now
  takes a JSON payload; the earlier `$10` bug is eliminated.

- [2026-12-07: Opt-in 2026 feature toggles in new-navigation](2026-12-07-new-navigation-feature-toggles.md)
  — extended `new-navigation` 1.1.0 with five off-by-default toggles for
  notebook templates, the new notebook flow, link preview, AI handwriting and
  AI search. Adds a KPP module that writes the stock KFT toggle files and
  patches the matching getters, plus a settings page and font install step.
  Local lint/build/fixture tests pass; not deployed. Records the exact 5.20.3
  symbols, the preserved `hw_fonts*.f32bin` (already extracted), and the
  blocked 12.3 GB WSL cleanup list.

- [2026-12-07: Scribe2025UI vs workspace new navigation](2026-12-07-scribe2025ui-comparison.md)
  — compared the GitHub plugin (`v2.0.0-r26`) with the workspace Carafe work on
  the exact 5.20.3 binary. All plugin signature patches match uniquely except
  the notebook "migration" patch, which targets the 0x3e validation gate, not
  the 0x3d migration gate. The plugin's 42 provider wrappers are already
  defined in `KPPMainAppV2` (so the preload copies cannot win), and its JS
  weblab hooks target `Weblab`/`KPPWeblab` rather than the real
  `KPPWeblabProvider`. Records the notebook and feature inventories and the
  rollback/blast-radius differences.

- [2026-12-06: New navigation on Scribe 2022](2026-12-06-new-navigation.md)
  — compared both 5.20.3 recovery images; UI bytecode/native host are identical,
  located the Carafe feature IDs and local weblab override files, and built the
  `new-navigation` kppmods extension. Final design uses the three real `T1`
  flag files (RAM-only is not viable for KPP's existence check), a `/mnt/us`
  backup with vfat-safe metadata sidecars, and a standalone `clear` recovery
  script. The `new-navigation-ram` companion now patches only the library-rearch
  gates and auto-restarts quickstepd. Real-device gestures, disable-to-stock and
  re-enable-to-Carafe are confirmed.

- [2026-12-02: KPP Mods scriptlet logo](2026-12-02-kppmods-logo.md) — imagegen
  caricature with DO NOT CROSS sign and scamazon wordmark. Portrait JPEG installed
  with user approval; checksums and automatic extraction pass. Real-device Home
  framebuffer confirms full book height and all text/arrow above the title strip.

- [2026-12-02: Clear KPP crash data scriptlet](2026-12-02-clear-kpp-crash-data.md)
  — exact indexer/dmcc report naming verified over real-device SSH; local deletion
  fixtures pass and device dry run finds 86 report files/sidecar folders. Scriptlet
  installed with user approval; checksum/syntax and installed dry run pass.
  Cleanup has not been run; library visibility is unverified.

- [2026-11-20: Browser unlocked](2026-11-20-browser-downloads.md) — built a
  guarded launcher removing Chromium's filename extension allowlist in memory.
  Exact browser digest/build ID checked; ARM hard-float native and UI builds pass.
  deployed1.2.0 replaces More → Web browser and routes About to a patched notice
  page. User click exposed Upstart0.6.6 rejecting setuid; local1.2.1 replaces it
  with su and passes a launcher regression. Deployed1.3.0 replaces the private
  launcher with the stock appmgrd start after finding Chromium never creates a
  window without the AppMgr URL handshake; a guarded `/tmp/framework/.profile`
  hook preloads the patch only for `su - framework /usr/bin/browser`. Device
  verified: visible stock browser window, patched bytes in memory, stop/start,
  zero runtime errors, backups recorded. Deployed1.5.0 restores the stock About
  pop-up and appends `Fuck amazon - patched` through a gettext preload in the
  pillow job (RAM overlay, no rootfs writes); verified with xwd captures and the
  disable/restore cycle.

- [2026-11-20: KPM live operation pop-up](2026-11-20-kpm-progress-popup.md)
  — deployed1.2.0 replaces bottom logs with live progress and Finish after completion;
  search, refresh and launch excluded. Checksums match, zero native errors; screen
  on Home after reload, pop-up not interactively verified.

- [2026-11-20: KPM UI polish and exact pagination](2026-11-20-kpm-ui-polish.md)
  — deployed1.1.1 adds centered cards/controls, readable badges, Clear search and
  exact Page X of N. Initial1.1.0 had native layout/text defects; corrected using
  measured margins and white surfaces. Read-only framebuffer verifies Browse,
  Installed badge and Page1of2; zero runtime errors. No clicks/navigation.

- [2026-11-20: Kindle package manager UI](2026-11-20-kindle-package-manager-ui.md)
  — new More entry with package browsing/search, install/removal, Upstart launch,
  repository management, local install and upgrades. KPM0.2.4 source/device schema
  researched; deployed1.0.4 has a user-confirmed bug opening Your Lists. User
  stopped clicks. Deployed1.0.5 replaces the rendered press handler/ID and passes
  stronger local regressions, checksum and runtime checks. No UI input during
  this deployment; user subsequently confirmed click-through works. One click then
  inspect is now required in AGENTS.md.

- [2026-11-20: Hide Recently added close button](2026-11-20-hide-recently-added-close.md)
  — companion extension requires Kindle upgrader; hides only the stock widget's
  close control. Corrected render-tree filter built and deployed; real-device
  framebuffer confirms widget remains visible with its x removed.

- [2026-11-13: Quick tools — SSH toggle and Reload UI](2026-11-13-quick-tools-ssh-reload.md)
  — new `quick-tools` extension adds two Quick Settings buttons with custom
  icons: a key-only dropbear server authenticated from KOReader's
  `settings/SSH/authorized_keys` (mirrored to tmpfs because dropbear rejects
  world-writable paths) and a UI reload through `kppmod reload`. Emulator: both
  buttons render, a UI tap starts and stops the server, SSH login with the
  KOReader key works, and the reload restarts KPP; zero extension errors.
  Records the dropbear `-D` permission rules, the broken development session
  and stalled-boot recoveries, and the emulator's touch-offset quirk.

- [2026-11-12: Hide all Amazon Home book ads](2026-11-12-hide-home-ads.md) —
  `hide-home-ads` hides template 18/5/13 recommendation rows and the rest of
  the merchandising cards, removes the feed scrollbar and stock Back to top, and
  keeps Owned content. Documents the FX/legacy Home class split, instance-property
  card factory, one-page/padding layout work, the disabled-extension deployment
  mistake and restoration, and real-device before/after verification.

- [2026-11-12: Stylus (canvas) keyboard](2026-11-12-stylus-keyboard.md) —
  the stock on-screen keyboard already contains a canvas/handwriting mode, but
  hides its touch/pen toggle unless weblab treatment `KINDLE_FEATURE_1429460`
  resolves to `T1` and HWR assets validate. Added the `stylus-keyboard` native
  preload for the `kb` job; emulator- and real-device-verified toggle, canvas and
  recognized suggestions. Includes the post-activation footer incident and fix.

- [2026-11-12: Workspace folders and adding books](2026-11-12-workspace-folders.md) —
  AddToWorkspace native gate33 and backend dependencies; subfolder method already
  true; live screen lacks creation tile, account registered, gate33 code unpatched;
  native tile/action configuration checks and registration callback wiring located;
  tile capability traced to configurator slot48; policy flag122 identified;
  exact capability name and live suppression unresolved. Experimental AddToWorkspace33
  RAM patch built and scanner-tested; backed-up emulator KPP restarted as PID25395,
  three-gate activation and backend initialization confirmed, zero native errors;
  emulator UI verified folder creation, adding a synthetic library document and
  moving it into the folder. Released1.2.0 (ec9565c), deployed with backups;
  real Kindle clean status and visible plus tile verified; user confirmed the
  deployed upgrade works. Cloud sync and reboot persistence not separately tested.

- [2026-11-11: Home Quick notes](2026-11-11-home-quick-notes.md) — reuse the stock
  LaunchPad to replace the Recent items books bar; discovery, native API guard,
  expanded preview default and verified Home layout; missing native client, disabled
  notebook backend; reference dump confirms platform gates, plugin registration and
  legacy notebook migration dependency; guarded two-feature native patch, Bootlin
  build and emulator testing with fake registration (Nov 12). Verified preview
  opens the editor, plus adds page2, and page2 persists through close/reopen;
  includes emulator boot/input/watchdog recovery and cloud-sync limitations.
  Deployed1.1.0 to the real Kindle; user confirmed everything works while online.
  Display name now `Kindle scribe 1'st gen upgrader` in source (rename not deployed).
- [2026-11-11: Hide Kindle+ on Home](2026-11-11-hide-kindle-plus.md) — the missed
  template-13 announcement, semantic renderer discovery, device permission flow,
  build/deploy steps and visual verification without device-side screenshot writes.

## Writing notes

Use `YYYY-MM-DD-topic.md` for a new investigation. Include the user-visible
problem, evidence and root cause, failed attempts and why they failed, final
changes, reproducible commands, validation and limits, backup/rollback paths,
and relevant repository/commit references. Update an existing note for follow-up
work on the same topic. Keep this index current.

Local addresses and usernames in these notes are redacted as `<kindle-ip>`,
`<old-kindle-ip>` and `<you>`. The history was rewritten on 2026-12-08 to remove
the original values from reachable commits; this remains a raw engineering log,
not a public setup guide.

Do not commit firmware, raw Home feed/account data, screenshots, credentials,
backups or build payloads. Use minimal sanitized examples. A successful build or
clean status is not evidence that a visual issue is fixed: record what was
actually seen, and whether the user confirmed the result.
