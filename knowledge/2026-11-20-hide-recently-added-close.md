# Hide Recently added close button — 2026-11-20

## Request and evidence

User requested a separate extension depending on Kindle upgrader which removes
the x from Home's Recently added widget when enabled. Upgrader's stable package
ID is `home-quick-notes` (display title Kindle scribe 1'st gen upgrader).

Ordinary shell inspection of existing WSL `~/kindle-plus.hasm` shows RecentlyAdded
function13009 creates HomeIconButton with `type: close` and
`testID: recently_added.header.close`. Its accessibility label is translated from
`homeapp.RecentlyAdded.close.button`; its handler emits the existing close event.
The stock renderer shows this control when `isOGDevice()` is false. Changing
device identity would have broader consequences and is unnecessary.

REA MCP tools were unavailable; installed CLI doctor reported Codex registration
drift. No registration changes were made. Evidence here comes from ordinary shell
inspection and the repository's existing offline Hermes resolver, not REA output.
No new firmware or full Home response was collected; no device commands ran.

## Implementation and failed approach

Code commit in nested kppmods repository: `094727c`.
New package `hide-recently-added-close`1.0.0 requires `ui-host` and
`home-quick-notes` through manifest `needs`, enforcing dependency enablement/order.
Wraps stock HomeIconButton default export and returns null only for the exact
close testID. Other controls render their original React component with original
props. Disposal restores the owned export; retained wrappers become transparent
and later patches remain owned by their authors. Does not change preferences or
restore an already dismissed widget.

New optional semantic signature `homeIconButton` uses `home-icon-button-`,
`components.iconbutton.label` and `formatHomeResourceAsFileUri`. Offline resolution
uniquely finds module1304 in the cached bundle; no numeric module ID is hardcoded.
First candidate used `buildIconImageStyleFromTokens`, a function name which is
not a referenced bytecode string, so the optional signature did not resolve.
Corrected it to the actual string above and explicitly checked resolution before
accepting the build. Discovery tables regenerated; package added to release.json.

## Reproduction and validation

From kppmods on Windows:

```powershell
node tools/check-hide-recently-added-close.cjs
node tools/check-home-quick-notes.cjs
node tools/check-hide-home-ads.cjs
node node_modules/eslint/bin/eslint.js extensions/hide-recently-added-close/main.js tools/check-hide-recently-added-close.cjs
git diff --check
```

All passed; formatting applied with repository Prettier. Tests cover exact close
filter, unrelated close controls, original props/component preservation,
dependency declaration, missing capability, unsupported export and disposal.

After copying changed extension, release.json and signatures.py into WSL ~/kppmods:

```sh
cd ~/kppmods
python3 tools/hermes/generate-tables.py
python3 tools/hermes/resolve-modules.py ~/kindle-plus.hasm --output /tmp/recent-close-modules.json
export KPPMODS_TOOLCHAIN_ROOT="$HOME/kindle-toolchain/arm-kindlehf-linux-gnueabihf"
cmake --preset kindlehf -DKPPMODS_BUILD_UI=ON
cmake --build --preset kindlehf
cmake --install build/kindlehf
file dist/kindlehf/usr/bin/kppmod
readelf -V dist/kindlehf/usr/bin/kppmod
```

Node24.18.0, established Bootlin toolchain; build/install succeeded. Rebuilt core
is ARM EABI5 hard-float, maximum required GLIBC2.34. Copied generated tables back
to source and rebuilt kppmod/new extension into Windows dist/kindlehf. Outputs
remain ignored. Existing other native payloads were not changed by this work.

## Limits, deployment and rollback

No Kindle writes, backups, deployment, enablement, reload or visual verification
performed. Local checks do not prove the live screen result. Future deployment
requires explicit permission per AGENTS.md for backup creation, payload changes,
activation, enablement and reload. Deploy only changed core/new package, preserving
all existing packages and enablement state; refresh SDK link manifest as required.
Record actual fresh PC/device backup paths when deployed. Existing backups are
not a substitute for a fresh backup before deployment.

Rollback after deployment: disable this extension and apply/reload with explicit
permission. Restore the newly recorded payload backup if needed; no rollback
was needed locally. Firmware updates may change the stock export or testID.
