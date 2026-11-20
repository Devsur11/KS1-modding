# 2026-11-20: Browser downloads without the extension allowlist

**Current version: Browser unlocked 1.1.0.** The follow-up below supersedes the
original dedicated-launcher behavior. Still local only, not device verified.

## Request and observed evidence

User requested a kppmods extension that lets the web browser download all file
extensions. Read-only SSH used the established real Scribe target and key.
No Kindle writes, process starts, UI navigation or downloads were performed.

`/usr/bin/browser` launches `/usr/bin/chromium/kindle_browser`, not the old
Mesquite browser. Old `/opt/var/local/mesquite/browser/javascripts/` files still
contain the AZW/PRC/MOBI/TXT rejection text, but changing those is not a fix for
the active Chromium browser. The Chromium executable itself contains the
`ShellDownloadManagerDelegate` rejection log and stock documents destination.

Local executable copy: `kppmods/.cache/browser-downloads/kindle_browser`.
SHA-256: `db72816ebd4e84248c3880c6febc3a1b8dcf3a1d33f24cd6f573f16c74090307`.
GNU build ID: `bc3263644be6909faacc659aa2a16038acb8ef17`.
No raw binary or disassembly committed.

## Root cause and implementation

Static Thumb disassembly traces the download allowlist loop to a PLT call to
`base::FilePath::MatchesExtension` at `0x3d692`. After temporary string cleanup,
`cbz r5` at `0x3d6b8` selects rejection at `0x3d6f0`. Fallthrough retains stock
target/confirmation processing. Extension `browser-downloads` replaces this one
two-byte instruction with Thumb NOP in process memory. It requires the exact
build ID, executable mapping, and original instruction plus next instruction.
Failure aborts this browser launch; it does not apply a guessed patch.

The root launch helper checks the full executable digest, validates the existing
kppmods Upstart overlay and creates a non-respawning transient job. The browser
runs as framework. The preload is injected into the normal browser script after
the privilege transition, so its `su -` branch does not discard LD_PRELOAD.
No stock browser files are changed. A second running browser blocks launch.

Open from Settings → Extensions → Browser downloads → Open browser, or the
provided launcher entry. A Close control stops only the extension-owned job.
The usual stock browser entry is unchanged. Disabling alone does not terminate
an already running browser; close it first. This deliberately uses an explicit
launcher rather than claiming an unverified global launch hook exists.

## Failed approaches and tool limitations

- Windows sandbox SSH/WSL failed; escalated read-only SSH/local build succeeded.
- WSL distro is `FedoraLinux-44`, not `Fedora`.
- REA MCP is absent; installed CLI 6.9.0 doctor reported missing Codex registration.
  CLI Ghidra decompile refused ARM ELF on Windows (provider supports PE there).
  No registration repair or engine installation attempted. Continued with the
  existing Bootlin objdump/readelf. ARM default disassembly was wrong for stripped
  Thumb code; `-M force-thumb` exposed the actual branch.
- Inline WSL bash command quoting lost a variable assignment. A local cache shell
  script fixed command transport; successful build used that script.

## Reproduction and validation

Code repository commit: `kppmods` **1eaa2e9**.

```powershell
python kppmods/extensions/browser-downloads/verify-browser.py kppmods/.cache/browser-downloads/kindle_browser
wsl -d FedoraLinux-44 --exec bash /mnt/c/Users/<you>/Desktop/kindle-modding/kppmods/.cache/browser-downloads/build.sh
```

The cache build script invokes the installed Bootlin `arm-kindlehf-linux-gnueabihf-g++`
with `-std=c++17 -shared -fPIC -Os -Wall -Wextra -Werror`, and the existing
`~/kppmods/tools/build/build-extension.cjs` under Node **24.18.0**. The ordinary
full build also discovers the new native CMake target via `release.json`:
`./Build-Kindlehf.ps1 -SyncFromWindows` (not run in this investigation).

Observed successful checks:

- ARM ELF32, EABI5 hard-float, maximum required GLIBC **2.4**, below device 2.35.
- Native compile, UI compile and `sh -n` passed.
- Verification script checked executable SHA, mapping, original bytes and decoded
  CBZ rejection destination. A modified local binary was rejected with exit 1.
- `git diff --check` passed.

Local staged payload: `kppmods/.cache/browser-downloads/payload/` (manifest,
compiled UI, script, README and native library). It is not deployed or committed.

## Limits, permission, backups and rollback

Device launch, app lifecycle integration, visible controls and downloading an
unsupported suffix are **not yet verified**. The intended result follows from
static control-flow evidence and remains subject to real-device testing.
No claim that every possible download works: inline content may still render,
and website auth, HTTP behavior, storage limits and other browser checks remain.
This does not add viewers for downloaded formats. Stock path remains
`/mnt/us/documents/`; filenames are not renamed to book suffixes.

No backup was created because nothing was deployed. Before deployment obtain
explicit permission for each device write operation under workspace AGENTS.md,
and create/record the normal pre-deploy backup. Separately authorize activation,
launch and test downloads, since these also write device state. Existing user
stop instruction remains in force for UI input until renewed permission.
Inspect the visible screen after each authorized navigation action.

Rollback: close extension-owned browser, disable/remove the extension and apply
with explicit permission. The memory patch dies with the process. Reboot clears
the transient job and RAM patch; no stock executable restoration is needed.

## Follow-up: Browser unlocked and existing More button

User requested renaming the extension to **Browser unlocked** and replacing the
existing **More → Web browser** button action with the patched launcher.
Implemented in nested `kppmods` commit **e13eb7b**, version **1.1.0**.
The package ID/directory `browser-downloads` remains stable; visible extension,
settings and launcher names now use Browser unlocked.

Read-only real-device executable strings confirmed the stock resource key
`chrome.header.overflow.menu.browser`. Previously cached More/row disassembly
confirms `MoreMenuItem` creates a native button whose onPress calls
`onNavigateFromMenu(item)`, and whose testID is the item ID. No navigation or
device writes occurred during this follow-up.

`more.js` wraps the stock More view's returned tree, matches exactly that resource
key, and replaces the browser row's actual native onPress plus outer dispatch
callbacks. It retains stock text, ID, enabled state, position and styling, skips
disabled rows, and never mutates cached menu objects. Other rows are unchanged;
no second More entry is added. Repeated presses share the pending launch command.
Failures show a footer-hidden error route instead of falling back to an
unpatched browser. Disposal makes retained handlers forward to stock behavior;
later errors from cancelled commands do not navigate after disposal.

Settings open/close controls remain available. Other browser entry points (e.g.
links inside books) are outside this More-only hook. An already running browser
still needs closing first. Device launch integration remains unverified.

Validation:

```powershell
cd kppmods
node tools/check-browser-unlocked.cjs
node node_modules/prettier/bin/prettier.cjs --check extensions/browser-downloads/main.jsx extensions/browser-downloads/more.js extensions/browser-downloads/manifest.json tools/check-browser-unlocked.cjs
git diff --check
```

The regression executes the stock row-shaped native press handler and verifies
that only unlocked launch runs, stock title/ID/style survive, disabled/non-browser
rows are unchanged, retained handlers revert after disposal, and KPM's real
More-entry hook works in both load orders. The initial test incorrectly required
prototype function identity after removing composed wrappers; it was corrected
to assert restored behavior and untouched returned stock tree. A wrapper retained
inside another extension's saved chain is intentionally inert after disposal.
All final checks passed. The local Bootlin/Node24 build and staging command above
was rerun successfully; ABI and GLIBC remain as recorded. No new backup or
deployment authorization has been given.
