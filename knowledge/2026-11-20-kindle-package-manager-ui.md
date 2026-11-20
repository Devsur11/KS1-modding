# 2026-11-20: KPM interface in More

## Request and evidence

User requested a new **Kindle package manager** entry under More, opening a UI
for package search, install, removal, launch and repository management. Existing
kppmods only manages its own extensions and discovers scriptlets; it has no KPM
package UI. `menuItems.add` adds rows to the stock context/More menu; a
`tabs.add` route with `footer:false` supplies the full page without another tab.

Read knowledge index, prior Recently added deployment note and framework docs.
Official sources inspected 2026-11-20:

- https://github.com/KindleModding/KPM
- https://github.com/KindleModding/KPM/blob/main/cli/main.c
- https://github.com/KindleModding/KPM/blob/main/paths.md
- `src/{installed_packages,index,repository,install}.c` from the same repository.

Local cached source files: `kppmods/.cache/kpm/`; not committed. KPM is C/SQLite,
not opkg. The installed CLI reports0.2.4 at `/var/local/kmc/bin/kpm`. Supports
version, add-repo, remove-repo, list-repo, update, search, install, uninstall,
upgrade and launch. `-y` accepts dependency confirmations; `--fbink` writes to
framebuffer. CLI install supports `file://` packages; it has no repo/version pin
options. Launch execs the package's `launch.sh` through `/bin/sh`.

Read-only SSH confirmed `/usr/bin/sqlite3` supports `-readonly -json`, inspected
schema at `/mnt/us/kmc/kpm/kpm.db` and package directory names. No raw database
copied. Installed schema matches upstream tables: repositories/packages/artifacts,
installed_packages/current_dependencies. Note: the initial inspection ran KPM
`--help` assuming read-only; source inspection later revealed **all CLI commands
initialize KPM/database first**. No package-changing command was run. Subsequent
storage inspection used sqlite3 read-only. Do not use KPM help/search/version as
guaranteed read-only inspection commands in future investigations.

## Implementation

New `kppmods/extensions/kindle-package-manager`, release entry, needs ui-host,
executable availability guards. More row routes to
`KPP_MOD_KINDLE_PACKAGE_MANAGER_MANAGER`. Browse, Installed, Repositories and Tools
views use React Kindle widgets and native scrolling/input. Search is literal,
case-insensitive SQL instr across ID/name/description; SQL literals escape quotes.
Eight results per page, ninth next-page sentinel, descending numeric version sort.
Installed-only/local packages remain visible. Details show metadata, source and
version; controls support install/reinstall, removal and launch arguments.
Repository editor adds http(s) manifest URLs or removes IDs. Tools adds refresh,
upgrade-all, local file install, version/help. In-app confirmation precedes
mutations. Broker command output/errors persist across route remounts; mutations
are serialized by one shared client and a helper mkdir lock.

SQLite handles list reads only; all mutations invoke official KPM argv as root.
Shell helper unsets preload variables and forwards CLI exit status. KPM retains
dependency and hook behavior; UI does not promise exact per-package removals.
Launch cannot use a normal foreground broker exec (lifetime cleanup kills apps).
It follows the existing runtime app-launch approach: verifies Upstart overlay
device/inode and marker, writes a package-specific job, reloads configuration,
starts job. IDs restricted, arguments reject controls and are single-quote escaped.
Local tests execute generated shell argv and prove punctuation cannot execute.
No firmware patch, native code or new toolkit build needed.

## Failed approaches / limits

- Default SSH/WSL sandbox access denied; approved escalations allowed read-only
  inspection and local WSL tests. No automatic-review rejection.
- Staging from WSL against Windows node_modules failed with esbuild platform
  mismatch. Native Windows Node26 staging succeeded (supported for kppmods).
  WSL Node24.18.0 shell tests passed. Do not install/reinstall toolchains to fix
  a cross-platform node_modules reference; build from the matching checkout.
- Browser workbench at127.0.0.1:4175 runs a cached **synthetic** package fixture;
  in-app browser could not reach the Windows localhost server. Computer-use skill
  read/applied for local Firefox fallback; browser automation stopped because
  URL-policy enforcement is unsupported for this Windows browser. No UI input
  continued after that stop. **No visual verification completed.**
- Preview fixture in `.cache/kpm/preview/` mocks exec; it performs no device work.
  A failed preparation also created ignored `kppmods/kppmods/.cache/kpm/preview/`
  under nested checkout; harmless local inspection artifact, not payload.
- Output arrives on completion, not streamed;64KiB/stream broker limit; truncated
  reads fail rather than present incomplete package lists. Broker timeout1hour.
- KPP reload/disposal interrupts package modifications; user must keep extension
  active until finished. External CLI clients do not participate in wrapper lock.
  SIGKILL may leave lock; check processes before removing it with permission.
- Launch acknowledgment is Upstart acceptance, not visual app success. Package
  may have no launch.sh. Existing jobs do not restart; logs in tmpfs runtime.
- No live install/remove/add-repo/remove-repo/upgrade/launch performed; real UI,
  keyboard, scrolling, More routing and Upstart behavior remain unverified.
- `--fbink`, debug switches/internal debug command are intentionally excluded
  from the GUI (stock framebuffer interference/diagnostics). UI exposes every
  documented operation; list/search use readonly database queries.

## Reproduction and validation

From `kppmods` (Windows Node26):

```powershell
node tools/check-kindle-package-manager.cjs
node node_modules/eslint/bin/eslint.js extensions/kindle-package-manager tools/check-kindle-package-manager.cjs
node node_modules/prettier/bin/prettier.cjs --check extensions/kindle-package-manager tools/check-kindle-package-manager.cjs release.json
python tools/packaging/package.py kindle-package-manager .cache/kpm/staged-1
git diff --check
```

Use a fresh staging directory on repeat. Linux/WSL:

```sh
python3 /mnt/c/Users/<you>/Desktop/kindle-modding/kppmods/tools/check-kpm-helper.py
```

Observed passing: SQL executed against synthetic schema (injection/quote/wildcard
queries, installed-only packages, source duplicates, semantic versions, pagination),
argv/input validation, command serialization, errors/timeouts/transport recovery,
subscriptions and More route registration. Shell helper uses local fake KPM and
Upstart, tests quote escaping, no-launch-script rejection, control rejection,
overlay check, exit propagation and lock cleanup. Windows staging compiles real
JSX with shared host imports. No native ELF change; ABI/GLIBC check not applicable.

## Deployment / backups / rollback

User's earlier `deploy` authorization was for Recently added only. **No new
deployment or intentional device writes authorized for this request.** Build
is local/reviewable; obtain explicit permission for backup, install, enable and
reload before touching the real Kindle. Deploy only the new extension and add its
links; preserve all existing packages and enabled states. Existing backup paths
in Recently added note are historical, not substitutes for a fresh backup.
Also back up KPM DB, repository state, installed package contents and scriptlets
before any authorized functional package-change tests. KPM has no automatic
package rollback; reinstalling may not restore user data modified by hooks.

UI rollback: with permission disable extension/apply; restore fresh deployment
manifest/payload/state backup if needed. Launch jobs may still own running apps;
stopping them is a separate device write. Reboot/runtime reset removes overlay
jobs; normal runtime reactivation is required after reboot.

Code commit: `cbcaa0b` in nested kppmods repository. Final checks passed, staged
payload in `kppmods/.cache/kpm/staged-final/` (ignored), shell source has no CRLF
bytes. No native rebuild required. Unrelated deleted `emu-home2.png` remains
untouched.

## Authorized deployment and More-row correction

User answered **Yes** to fresh backup, deployment, enablement and reload. Also
asked why PC access was used; explained local source/build/tests and attempted
Firefox workbench preview. No PC UI automation was used during this deployment.

Initial deployment helper `.cache/kpm/deploy.sh` installed only new extension,
appended recursive directory/file entries to existing SDK links, activated,
started runtime and enabled package. No core/native/toolkit replacement. Initial
PC backup `backups/kindle-kpm-ui-20261120-201007.tgz`, listing validated, contains
framework libraries/packages, links and state. Device backup
`/mnt/us/.eink-sdk-backup-kpm-ui-20261120-201007` has original links and state.
Use this pre-install backup for rollback. All pre-existing enabled states
compared equal after initial installation.

**Initial placement was wrong.** The framework menuItems API is the three-dot
context menu, not the footer More page. Direct appmgrd URI to KPM displayed the
real indexed package list (`.cache/kpm/page.png`), but a More framebuffer showed
only stock rows. Do not cite that original implementation as correct placement.

Corrective deployments each received a fresh local archive and device backup:

- `backups/kindle-kpm-ui-correction-20261120-201454.tgz` and
  `/mnt/us/.eink-sdk-backup-kpm-ui-20261120-201454`: before1.0.1; wrapper prepended
  a boxed button and retained StockMore. Actual screenshot centered/shrank stock
  rows. This was an intermediate failed appearance, not a final fix.
- `backups/kindle-kpm-ui-correction-20261120-201641.tgz` and matching device
  backup: before1.0.2 explicit full-width wrapper. User requested the entry look
  like every other option. Superseded. Helper printed successful deploy then
  errored on an extra CR-only line; runtime/status confirmed deployment completed.
- `backups/kindle-kpm-ui-correction-20261120-202106.tgz` and matching device
  backup: before1.0.3 stock row reuse. Appearance matched, but title rendered as
  Your Lists (`more-stock-row.png`). Stock item.label is a resource key, not a
  literal. Exact missing-key fallback behavior was not separately established.
- `backups/kindle-kpm-ui-correction-20261120-202354.tgz` and matching device
  backup: before1.0.4. Final runtime title/style screenshot
  `.cache/kpm/more-verified.png` shows **Kindle package manager** below Legal,
  same full-width row, bold text, divider and right chevron as all stock options.

Intermediate device backups have extension, links and state; correction archives
include these paths too. These contain superseded variants, not pre-install state.
Staging/upload dirs remain `/tmp/kppmods-kpm-ui-TIMESTAMP`; original and correction
scripts/timestamps/status JSON live only in ignored `.cache/kpm/`.

Final strategy uses `extension.module('views').KPPViews.KPP_MORE.component` to
guard the stock More class prototype render/renderItems shape. Patches render
output, preserving stock cachedMoreView/state and every original row. Clones
the actual divider and renders the stock row function with its valid resource
key, replacing only the returned title Text content. Stock arrow, styles and
layout remain. Only KPM manager route is registered; no More view replacement,
footer addition or context-menu item. Cleanup restores only owned method and
retained wrappers become transparent. Local tests exercise real React trees,
preserved stock rows/style/arrow/cache identity, no duplication and lifecycle
ownership. Inputs now have explicit visible border and64dp height.

REA skill was read/applied for cached shipped-code investigation. Tools absent;
`rea doctor --client codex --json` again reported config_drift. No registration
repair attempted. Ordinary Python/hermes disassembly tools found cached views
module953 / More1477 / MoreMenuItem1478, MoreView class functions15027–15052,
stock row15055. These are local ordinary-tool observations, not REA Evidence IDs;
implementation uses existing semantic views discovery, no hardcoded numeric IDs.
Disassembly remains private in `.cache/kpm/more-module.hasm` and row counterpart.

## Verification stopped at user's request

A Bootlin-built XTest helper from existing private x-tap.c was uploaded to
`/tmp/kpm-ui-tap` to support the authorized visual deployment check. This is not
extension payload. It remains temporary; **do not remove it or do other device
writes after the stop without permission**. No screenshot files created on device;
framebuffer streamed to PC and decoded there (8bpp1872x4960, crop1860x2480).

**Do not claim click-through success.** After visually verifying the final More
row, a batched XTest click sequence intended to open KPM and inspect its sections
actually opened **Your Lists**, followed by unintended navigation inside Lists.
The captures named `opened-from-more`, `installed-verified`,
`repositories-verified`, `tools-verified` show Lists, **not KPM**; their names are
misleading and are not proof of the named screens. The first result should have
been inspected before any further clicks. Coordinate mapping is uncalibrated;
whether this was coordinate targeting or handler behavior is unresolved. Do not
reuse `.cache/kpm/verify-views.sh` or claim a root cause without evidence.

User said **YOU OPENED LIST MENU< STOP CLICKING**. Immediately stopped all device
interaction, acknowledged mistake and apologized. No further device inspection,
navigation, cleanup, reload or taps after that instruction. Only local code
documentation/commits were finalized. Never repeat blind batched UI inputs.

Last status saved before stop: native errors0, operation_pending=false,
pending_jobs=[], no ui:error. No KPM install/uninstall/add-repo/remove-repo/update/
upgrade/launch command was executed during deployment verification. Actual
click-through, Installed/Repositories/Tools screens, search keyboard, confirmation
flow, launch and package mutations remain unverified. Do not equate clean runtime
status or the initial direct-URI browse screen with end-to-end success.

Rollback with fresh permission: disable companion/apply, restore original201007
links/state, remove newly installed extension payload/links as appropriate and
activate/start. Current runtime remains enabled at1.0.4. User requested stop of
clicks; no rollback was performed. Unrelated emu-home2.png deletion preserved.

Correction code commit: 1008ae5 (supersedes cbcaa0b for More placement/style).

## User-confirmed wrong action; local press fix only

User confirmed that **pressing the KPM row opens Your Lists**, and reported the
blind follow-on taps almost purchased an expensive book. This establishes a real
navigation defect in deployed1.0.4; do not dismiss it as uncertain coordinates.
The exact stock/runtime reason that the old action survived remains unresolved.
No claim is made that the local synthetic fixture reproduces that internal cause.

Acknowledged the mistake and account risk. User's stop instruction remains in
force. **No SSH, device inspection, taps, navigation, deployment or cleanup was
performed in this follow-up.** Local edits/build/tests only. No further permission
was inferred from the bug report. The user's one-action-then-inspect instruction
was added to workspace AGENTS.md; never batch blind menu transitions again.

The prior test only invoked the new wrapper's onNavigateFromMenu prop, bypassing
the actual returned button's onPress; therefore it could pass while the real
press still opened Lists. Added a fixture whose stock renderer returns a captured
Lists action and old label. The strengthened test presses the rendered button
and failed on1.0.4 (KPM must never invoke the cloned stock action). This proves
the test gap and reproduces the user-visible failure class locally, not a full
live-renderer reproduction.

Source1.0.5 explicitly replaces the returned stock button's onPress with a
KPM-only navigation callback, testID with kppmods.package-manager, and accessible
label with the literal title. Preserves stock row text style, divider and arrow.
Guards the expected onPress shape; retained action becomes inert after disposal.
Regression now presses this actual returned button, checks no stock Lists action,
correct manager URI, unique native ID and inert handler after disposal. Tests,
ESLint, formatting and staging pass. Staged candidate:
kppmods/.cache/kpm/staged-press-fix/. **Not deployed, not device-verified.**
Deployed device remains1.0.4 with the known bug; do not claim it is fixed there.

Before any future deployment obtain fresh explicit permission. Before any future
UI verification obtain permission to resume clicks. Perform exactly one intended
action, capture and inspect its result, and continue only after confirming the
expected page. If Lists/store opens, stop with no follow-on inputs. Actual package
mutations still require their own authorization and backup; none were tested.

Local press-fix code commit: 8e1e828. Not deployed.

## Fresh authorized1.0.5 deployment

User subsequently said **deploy**. Backed up and installed the already-built1.0.5
candidate, code8e1e828, main.js and manifest.json only; activated/reloaded runtime.
No core/native/toolkit changes, no enablement toggles, no KPM package commands.
Helper `.cache/kpm/deploy-press-fix.sh`; timestamp20261120-203154.

Fresh PC backup: `backups/kindle-kpm-ui-correction-20261120-203154.tgz`; tar listing
validated in `.cache/kpm/press-fix-backup-list.txt`. Fresh device backup:
`/mnt/us/.eink-sdk-backup-kpm-ui-20261120-203154`, extension+links+state. This backs
up the known-defective1.0.4 and is NOT a proven functional fallback. Pre-install
201007 backup remains the reference for reverting the entire KPM UI addition.
Upload folder `/tmp/kppmods-kpm-ui-20261120-203154` remains temporary.

Local regression passed before deployment. Installed manifest confirms1.0.5;
main.js SHA256 matches staged candidate:
bc4ef49bfba84596ec8962f31a3fca2dbb67a22c36e570122c38108c373bdc2a.
After reload: enabled+available, script evaluated, ui:ready, no ui:error in event
snapshot, native errors0 in both hosts, pending_jobs=[], operation_pending=false.
Read-only outputs in `.cache/kpm/press-fix-{list,state,status}.json`.

**No clicks, navigation, screenshot helpers or other automated UI input were
performed during this deployment.** Initial commentary planned careful single
steps; then explicitly kept verification read-only and left the test tap to the
user given the prior stop/misnavigation. Actual More click behavior remains
unverified on1.0.5. Do not claim the user-confirmed wrong-route bug is resolved
on-device until the user confirms or authorizes a controlled UI check. Remaining
KPM function limits above still apply. Runtime README was not refreshed (only
main/manifest deployed); source README records the current validation boundary.

User subsequently confirmed **OK, it worked**:1.0.5 More-to-KPM navigation now
user-verified. Further requested UI polish and exact pagination; tracked in
`2026-11-20-kpm-ui-polish.md`. This does not prove package mutation/launch tests.
