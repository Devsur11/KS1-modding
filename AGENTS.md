# Agent instructions — Kindle UI work in this folder

## Shared knowledge (required)

Use `knowledge/` in this workspace as the designated, version-controlled knowledge
folder. Read `knowledge/README.md` and relevant notes before investigating an issue.
After meaningful debugging, implementation, build or deployment work, create or
update a dated topic note there and add it to the index. Record the symptom,
evidence, root cause, failed approaches, final fix, reproducible commands,
validation, limitations and backup/rollback references. Distinguish observed
results from assumptions; update the note when an attempted fix fails.

Keep secrets, raw firmware, full Home responses, screenshots and build outputs
out of Git. Store local inspection artifacts in `.cache/` and reference
them from the note when useful. Capture only minimal, sanitized examples in notes
or tests. Each submodule is a separate Git repository: commit code there,
commit knowledge and workspace instructions here, and record the code commit in
the knowledge note. Do not include unrelated user changes.

Prefer the real Kindle for inspection and verification. Use the emulator only
as a last resort; its startup can take about half an hour. Start with read-only
SSH inspection and local builds, then obtain permission for device writes below.
For UI fixes, verify the visible screen, not just clean runtime status. Screenshots
already on the device and read-only framebuffer copies can be inspected without
creating files on the Kindle. See `knowledge/2026-11-11-hide-kindle-plus.md`.

For every Kindle UI click/navigation, inspect the resulting screen before issuing
another UI action. Never batch assumed menu transitions or reuse coordinates
across unverified screens. If the wrong screen opens, stop and diagnose; do not
continue clicking. Do not interact with shopping/purchase controls. A user stop
instruction remains in force until fresh explicit permission. This follows the
user's 2026-11-20 instruction after the defective KPM entry opened Your Lists.

## Device write permission

Ask the user for explicit permission before every write operation on the Kindle.
This includes deployment, runtime activation/start/reload, enabling or disabling
extensions, configuration changes, and creating or deleting device-side files
(including backups). Read-only SSH inspection and local workspace edits may
proceed without asking. Do not infer device-write permission from a request to
build an extension.

Target device (verified, do not re-detect): Kindle Scribe 1, firmware 5.20.3
(only supported version), ARMv7 hard-float → **kindlehf** profile, glibc
**2.35**, `/app/bin/KPPSimpleLauncher` present, eink-sdk + kppmods already
installed and running.

SSH and tool paths come from the repository `.env` (copy `.env.example`). Never
hardcode the address, port, user or key in scripts, docs or commits; add new
settings to `.env.example` and read them through `scripts/lib/kindle-env.sh`.

## Repository map

This folder is the parent repository. Upstream projects are submodules and are
recorded by commit; edit them inside their own checkouts.

| Path | Role |
| --- | --- |
| `kppmods/` | Submodule: framework, extensions, build system (fork branch `main`) |
| `eink-opkg-beta/` | Submodule: opkg bootstrap + `kindlehf`/`kindlepw2`/`kindle5` feeds |
| `react-kindle/` | Submodule: component toolkit |
| `eink-emulator/` | Submodule: optional emulator reference (WSL runner is a separate clone at `~/eink-emulator`) |
| `scripts/windows/` | PowerShell entry points |
| `scripts/build/` | Host setup, toolchains, cross-build |
| `scripts/device/` | Backup, deploy, cleanup |
| `scripts/emulator/` | Optional QEMU loop |
| `scripts/lib/kindle-env.sh` | Shared paths, SSH and toolchain helpers |
| `docs/` | User-facing step-by-step guide |
| `knowledge/` | Dated engineering notes |
| `backups/` | Device backups (ignored) |
| `tests/` | Offline fixtures |

Do not commit `dist/`, `build/`, `backups/`, `.cache/`, device dumps or
credentials. Commit submodule changes in the submodule, then pin the new commit
here. See `docs/10-reference.md` for the submodule workflow.

## A. kppmods extensions (integrate INTO stock UI)

Use for: launcher tabs, Settings pages, Quick Settings controls, status items.
Reference: `kppmods/docs/extensions.md`, `extension-api.md`, `manifest.md`.

1. Scaffold `kppmods/extensions/<id>/` with `manifest.json`:
   `{"schema_version": 2, "id": "<id>", "version": "1.0.0",
   "title": "...", "needs": ["ui-host"], "ui": ["main.jsx"],
   "settings": {...defaults...}}`. Keep `id` lowercase, version semver.
2. `main.jsx` must export `activate(extension)`. Register UI via
   `extension.tabs.add({id, title, component})`, hide stock items with
   `extension.tabs.hide(stockId)`, rename stock footer buttons with
   `extension.tabs.retitle(stockId, title)` (custom API added in this
   checkout — see Field notes). Components come from
   `react-kindle` (`KindleProvider`, `Button`, `Text` — wrap everything in
   `KindleProvider firmware={...} applicationId="com.lab126.KPPMainApp"`).
   Persist with `useSetting(key, default)` from `@kppmods/react`; never use
   browser `div`/`button` — they do not render on device. Register disposers via
   return value or `extension.onDispose`.
3. Add the directory name to `kppmods/release.json` `extensions` (default builds
   only include listed extensions).
4. Develop in the browser workbench (no device needed):
   `cd kppmods && npm run dev -- --package <id>`, open http://127.0.0.1:4173.
   The inspector shows activation/setting/action events. `useSetting` persists
   to localStorage here; device state is separate.
5. Ship it: `.\scripts\windows\Build-Kindlehf.ps1 -SyncFromWindows`,
   then `.\scripts\windows\Kindle-Deploy.ps1` (auto-backs-up), then on device
   `kppmod enable <id>` (or Settings → Extensions → Apply). `kppmod list` /
   `kppmod status` must show it with no native errors.
6. Rules: one extension per directory; UI-only changes need no native rebuild
   but this repo's flow rebuilds all (fine, ~10 min). Native libs, manifest
   `needs`/`native` fields, settings schemas, host/toolkit changes can NOT be
   live-pushed — they need build + deploy + reload. There is no opkg rollback;
   the backup tarball is the rollback.

## B. react-kindle standalone apps (full-screen, beside stock UI)

Use for: self-contained apps launched via KPPSimpleLauncher
(deployed to `/mnt/us/extensions/<Name>`). Template: copy
`react-kindle/examples/basic/` to a new sibling dir (e.g., `MyApp/`), then
`npm run pack:library` in `react-kindle/` and `npm install <tarball>` in the
app dir (do not build inside `react-kindle/apps/` — Metro chokes on the
monorepo's duplicate package names; always use the standalone flow below).

1. Copy `react-kindle/examples/basic/` to a sibling dir, rename in `app.json`:
   `{"name": "MyApp", "id": "com.lab126.MyApp", ...}` — id must be
   `com.lab126.` + letters/digits, starting with a letter. Edit `App.js`;
   import controls from `react-kindle`. Session-only state by default; write
   your own persistence if needed.
2. Toolchain: Node 16.20.2 ONLY (`export PATH="$HOME/node16/bin:$PATH"` in WSL;
   repo `engines` pins `16.20.x`, Metro 0.66 breaks on newer Node).
3. Build offline for this device: `npm run build -- 5.20.3` → payload in
   `build/apps/<Name>/5.20.3/` (`js/app.hbc` = Hermes bytecode 84,
   `entry.js`, `config.appmgrd`, `target.json`). Firmware ≥5.18 selects the
   `unified` styling profile automatically. Build warnings about
   `performance`/`MessageChannel`/`requestAnimationFrame` are benign (provided
   by the KPP runtime).
4. Deploy: read the connection from `.env` and pass it, e.g.
   `npm run deploy -- --host "$KINDLE_HOST" --port "$KINDLE_PORT"
   --identity "$KINDLE_KEY" --launch` (or substitute the values). It
   auto-detects firmware from `/etc/prettyversion.txt` and ABI-checks binaries.
   Stop the app on device before redeploying.
5. Rules: keep the app's `package-lock.json`; if `react-kindle` source changes,
   repack the tarball and `npm install <tarball>` in the app. Never commit
   `build/` output.

## Field notes (learned the hard way — read before changing framework or deploy)

- **Component-less registry items are hazardous.** `hide`/`retitle` items have no
  component, so every loop that assumes one must exclude them: route creation
  and footer buttons in `ui/adapters/tabs.js`, `visibleTabs` in
  `preview/app.jsx`. Missing an exclusion creates a phantom tab that freezes
  KPP when pressed. Validation in
  `ui/host/contributions.js` must also skip the component requirement for them.
- **Direct-copy deploy must replicate opkg hooks.** `tools/packaging/ipk.py`
  `postinst` copies `kppmods.sh` to `/mnt/us/documents/kppmods.sh` (the library
  scriptlet). `scripts/device/kindle-deploy.sh` does this; if you add payload
  paths, mirror any new `postinst` behavior too.
- **Runtime links come from manifests, not the filesystem.** `activate` only
  links what `/mnt/us/.eink-sdk/manifests/*.links` describes (applied via
  `eink-sdk-links apply`). Direct-copied files are invisible until
  `scripts/device/kindle-deploy.sh` regenerates `manifests/kppmods.links`. On
  redeploy it `remove`s the old manifest first so deleted files don't leave
  stale links.
- **Device tar is BusyBox.** No GNU flags (`--ignore-failed-read` breaks the
  whole archive). Build file lists with `[ -e ... ]` tests instead.
- **Reboots wipe runtime state by design** (`/var/run/*`, Upstart overlay).
  `/mnt/us/.eink-sdk` (payload + manifests) survives. Never "fix" a reverted
  UI with a redeploy — re-run activate + start.
- **Fresh-install enabled set is repository-defined.** Deploy writes the
  initial disabled set to `/mnt/us/.eink-sdk/var/lib/kppmods/disabled.json`
  only when absent. Enabled: `launcher`, `scribe-toolkit`,
  `kindle-package-manager`, `system-tools`, `browser-downloads` (plus required
  `ui-host`/`mod-manager`). Everything else starts disabled; `ui-host` and
  `mod-manager` cannot be disabled.
- **glibc ceiling is the gate.** Binaries must need ≤ device glibc (2.35 here;
  check with `readelf -V | grep GLIBC`). Never use the Fedora system gcc for
  device binaries. If the ceiling changes (new firmware), re-verify before
  deploying.
- **eink-opkg-beta is the device installer only.** It provides opkg + feeds on
  the Kindle; it is NOT the private packaging SDK (`release.py --sdk` needs a
  checkout with `support/scripts/build-opkg`). Don't go looking for IPK
  building here.
- **SSH from WSL needs staged keys.** Keys under `/mnt/c` fail OpenSSH
  permission checks — `scripts/lib/kindle-env.sh:ensure_key` copies to `~/.ssh`
  with 600. Keep it.
- **Metro vs monorepo.** Never build apps inside `react-kindle/apps/` (haste
  duplicate-package collision). Standalone dir + packed tarball only.
- **Watch the real disk, not WSL's.** `df ~` shows VHD fantasy (~900G free);
  the truth is `df /mnt/c` (host drive, ~18G here). QEMU build + base images
  need ~5-7G. Deleted files don't shrink the VHD until a compact
  (`wsl --shutdown` + Optimize-VHD, kills all jobs — maintenance only).
- **Node matrix.** kppmods UI/workbench: Node 24+ (WSL) / 26 (Windows fine).
  react-kindle apps: Node 16.20.2 ONLY (`~/node16`), Metro 0.66 breaks on new
  Node. Wrong Node is still the #1 failure.

## Emulator loop (Scribe 1, fw 5.20.3) — last resort

The user considers this emulator too slow for routine work: prefer decompiled
reference and targeted real-device tests, and use the emulator only when those
cannot answer the question. The old 5.20.1 instance (`scribe1-5201`) and its
firmware profile/base image were removed on 2026-12-07; only the 5.20.3 instance
remains.

Runner checkout is `~/eink-emulator` (WSL); the Windows `eink-emulator/`
submodule is the pristine record. Known deviations baked into the runner, do not
"fix":
- QEMU is at branch-tip `b75b93c`, committed locally in the runner. The
  upstream pin `0b90580` is orphaned (404 everywhere, GitHub won't serve it),
  and `.gitmodules` still points at it. `qemu.py`'s plain `submodule update`
  is satisfied by the local commit.
- WSL git needs `url.https://github.com/.insteadOf git@github.com:` or the
  qemu submodule hangs on SSH auth forever.
- `~/bin/kindletool` is a wrapper feeding stdin from /dev/null; the real
  binary is `kindletool.real`. KindleTool fatals on `freopen(NULL,stdin)`
  under headless `wsl --exec` (see `scripts/tools/wsl-kindletool-wrapper.sh`).
- Instance `EMU_MACHINE` (sample `scribe1-demo`) is not running by default;
  start it with `bash scripts/emulator/run.sh`. SSH uses `$EMU_USER@$EMU_HOST`
  on `$EMU_SSH_PORT` with `$EMU_KEY` (`scp` needs `-O`); QMP socket is
  `$EMU_DIR/machines/$EMU_MACHINE/$EMU_MACHINE.qmp.sock`. The emulator ports
  deliberately avoid the real Kindle's SSH port. `run` blocks forever — it ends
  only via `eink-qmp.py ... quit`.
- Deploy: `bash scripts/device/kindle-deploy.sh --emulator --target kindlehf`.
  Backup/links/scriptlet logic is target-agnostic.
- Verify: `kppmod status` (all packages, native errors 0), then
  `bash scripts/emulator/wsl-emu-verify.sh` (PPM + PNG). Always PPM — this QEMU
  build has no libpng, so the PNG path errors out.
- `kppmod status`/`list` print EMPTY while the broker is still preparing
  after a reload, and SSH stalls under first-boot load. Both are transient:
  wait, re-check `pending_jobs`, do NOT redeploy blindly. Same for
  "KPP did not register with LIPC" right after a reload under TCG.
- After guest reboot: re-run activate + `kppmods-start` (or the KPP Mods
  scriptlet). Instance persists on disk. Throwaway runs:
  `bash scripts/emulator/run.sh -- -snapshot`.
- The guest is 5.20.3 (libc 2.35) — the same Bootlin kindlehf build as the
  real device deploys unchanged.
- Graphical runs: QEMU was rebuilt with SDL (`scripts/emulator/wsl-emu-sdl.sh`,
  needs `SDL2-devel` + reconfigure). `scripts/windows/Emu-Graphical.ps1` opens
  the instance in a WSLg window (keeps the configured emulator ports so agents
  can still SSH while you watch).

## Verification checklist (both tracks)

- [ ] Correct Node (24 for kppmods UI, 16.20.2 for apps) — wrong Node is the #1 failure.
- [ ] `.env` exists locally with `KINDLE_HOST` and the key; `.env` is not staged.
- [ ] kindlehf target, ARM ELF, max GLIBC ≤ 2.34 (`readelf -V | grep GLIBC`).
- [ ] Backup exists in `backups/` before deploy; device-side backup noted.
- [ ] Post-deploy: `kppmod status` clean (extensions) or app launches via
  KPPSimpleLauncher with no `ui:error` (apps).
- [ ] If UI reverts after reboot: re-run activate + kppmods-start (see top),
  do not redeploy blindly.
- [ ] kppmods submodule pin pushed to the fork before publishing the parent repo.
