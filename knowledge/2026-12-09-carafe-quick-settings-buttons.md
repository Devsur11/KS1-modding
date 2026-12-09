# Carafe Quick Settings buttons inert — 2026-12-09

## Symptom

On the 5.20.3 Carafe quick-settings panel the extension **SSH** (toggles row)
and **Reload UI** (shortcuts row) controls were visible, but tapping them did
nothing. The icons and labels rendered; no action, no SSH state change, no UI
reload.

## Evidence and root cause

The Carafe adapter appended plain React Native `Pressable` elements. Stock
Carafe rows do not use RN pressables: the decompiled 5.20.3 bundle
(`/app/KPPMainApp/js/KPPMainApp.js.hbc`, HBC 84) shows both
`QuickActionsToggles.renderToggleButton` (module 2821) and the shortcut tile
(module 2825) render the stock **KPPButton** class in module **476**.

KPPButton owns the native press gesture: its `buttonIn` / `buttonOut` methods
track `isButtonDown`, and `press` only calls the component's `onPress` after the
native button delivered that sequence. A bare RN `Pressable` has no such native
gesture in this renderer: it renders (so the control looks present) but never
receives a tap, which matches the reported "nothing happens".

The previous adapter note (`2026-12-07-carafe-quick-settings.md`) fixed an
earlier render failure by treating the RN `Pressable` memo object as a valid
element type. That made the controls visible but left them without a working
touch path.

## Fix

Code commit `dc148d3` in `kppmods`.

- Added a semantic signature `kppButton` to
  `tools/hermes/signatures.py`, using the module's own gesture strings
  (`press_driven`, `fixed_duration`, `twoFingerPressIn`). The resolver returns
  module `476` on the Scribe 1 5.20.3 bundle and the combination is unique.
- Regenerated `src/runtime/hermes/tables.inc` with
  `tools/hermes/generate-tables.py`.
- `ui/adapters/quick-settings.js` now resolves `kppButton` and uses that class
  for both the Carafe toggle and shortcut controls. `Pressable`/`View` remain
  only as fallbacks when the stock button module is absent. `disabled` is also
  passed while an action is pending.
- `tools/check-quick-settings.cjs` now renders with a KPPButton mock, asserts
  both controls are KPPButtons (not Pressables), presses the rendered buttons,
  and verifies the dispatched actions are `quick-tools:ssh-toggle` and
  `quick-tools:reload-ui`.

## Validation

Local, on 2026-12-09:

```
node tools/check-quick-settings.cjs
  -> Carafe quick-settings toggle and shortcut insertion checks passed
node tools/check-kindle-package-manager.cjs
  -> KPM checks passed
npm run lint
  -> clean
npx prettier --check ui/adapters/quick-settings.js tools/check-quick-settings.cjs
  -> All matched files use Prettier code style!
```

Resolver against the extracted 5.20.3 bundle:

```
kppButton: 476
kppImage: 556
carafeQuickActionsToggles: 2821
carafeQuickActionsShortcuts: 2825
```

`scripts/windows/Build-Kindlehf.ps1 -SyncFromWindows` succeeds; the built
`kppmod` needs at most `GLIBC_2.34` (device has 2.35).

The `tools/check-home-quick-notes.cjs` check fails because that extension was
merged into `scribe-toolkit` and its directory is gone; this is pre-existing and
unrelated.

## Real-device deploy and confirmation (2026-12-09)

Deployed the rebuilt kindlehf payload at 19:13 with user permission.

- PC backup: `backups/kindle-backup-20261209-191252.tgz`
- Device backup: `/mnt/us/.eink-sdk-backup-20261209-191252`
- Runtime: `runtime.fX4kRx`
- `kppmod status`: `kppButton: 476`, `quick-tools` active and script
  evaluated, native `errors: 0`, `pending_jobs: []`.
- Read-only framebuffer capture
  `kppmods/.cache/carafe-buttons/after-deploy.png` shows the Carafe quick
  settings with SSH in the toggles row (filled because KOReader's server was
  running) and Reload UI in the shortcuts row.
- **The user tested both buttons on the device and confirmed they work.**

Remaining environment issues (not code):

- The repository `.env` still points at the sample `192.168.1.50`; the real
  device is reachable at the address recorded in `~/.ssh/known_hosts`. The
  deploy used explicit `--host/--port` overrides. Update `.env` so the wrapper
  scripts use the right device.
- Emulator verification remains unavailable: the `scribe1-5203dl` overlay's
  base image chain is broken because
  `kindle-scribe-1-917cc909030549c2.qcow2` was removed in the 2026-12-07
  cleanup.

## Files

- `kppmods/ui/adapters/quick-settings.js`
- `kppmods/tools/check-quick-settings.cjs`
- `kppmods/tools/hermes/signatures.py`
- `kppmods/src/runtime/hermes/tables.inc`

Related earlier note: `2026-12-07-carafe-quick-settings.md`.
