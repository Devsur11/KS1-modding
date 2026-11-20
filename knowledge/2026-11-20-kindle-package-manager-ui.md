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
