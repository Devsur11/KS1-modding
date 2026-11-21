# 2026-11-20: Browser downloads without the extension allowlist

**Device: Browser unlocked 1.2.0, launch broken; local correction: 1.2.1.** Follow-ups below supersede
the original dedicated-launcher behavior. Runtime activation is verified;
browser launch, About routing and downloads remain interactively unverified.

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

## About notice and authorized deployment

User explicitly said **Deploy**, requested patched information in About Browser,
then specified the exact text **Fuck amazon - patched**. This authorizes the
backup/install/enable/reload sequence. It does not revoke the prior stop on UI
input, so no taps, browser launches or download tests were performed.

Implementation is nested `kppmods` commit **d3fddc3**, version **1.2.0**.
The About text lives in a footer-hidden extension About Browser page, with a
Back to browser control and explanation of download behavior. The existing
patched browser's About action is routed there by a narrow native
`LipcSetStringProperty` interposer. It only redirects calls to
`com.lab126.pillow` for `pillowAlert`/`customDialog` containing the exact quoted
About alert identifiers, and only after the in-memory allowlist patch succeeds.
Unpatched processes and all other dialogs forward unchanged; if appmgrd refuses
the route, it falls back to the original About request. This replaces the About
dialog with our About page, rather than editing stock firmware/localization.

Read-only browser Thumb tracing established the About routine at `0x45a40`:
context-menu requests use `aboutBrowserAlertForContextMenu` and `pillowAlert`;
the other About path uses `about_browser_dialog` and `customDialog`.
Pillow's copied HBC confirms stock About rendering uses its own localized text.
All copied binaries, catalogs/disassemblies remain in the ignored cache.

Preflight caught and corrected two untested assumptions: the runtime user is
`framework` but its group is **javausers**, not framework; the imported LIPC
symbol is **LipcSetStringProperty**, not lowercase. Final library exports the
actual uppercase symbol. Maximum required GLIBC is now **2.34** (dlsym), still
within the device ceiling. The final ARM hard-float build and UI compile passed.
Host-only `tools/check-browser-about.cpp` exercises patched/unpatched About,
both identifiers, forwarding unrelated dialogs, and fallback on route failure.
All checks pass, as do More-hook regressions, formatting and diff checks.
Fedora system g++ built only this host test; Bootlin built the deployed library.

First deployment attempt timed out on its initial read-only list operation,
before any backup or device write. User then woke the Kindle and replied Done.
Retry completed with fresh backups:

- PC: `backups/kindle-browser-unlocked-20261120-224004.tgz` (listing validated;
  existing framework payload, manifests and state).
- Device: `/mnt/us/.eink-sdk-backup-browser-unlocked-20261120-224004` (links/state;
  package was absent before deployment).

Reproducible local helpers:
`kppmods/.cache/browser-downloads/build.sh`, `check-about.sh`, `deploy.sh`,
`verify.sh`. The deploy helper is first-install only and refuses an existing
package. It installed only this new extension, appended its SDK links, applied
links, activated/started runtime and enabled the package. Existing enabled states
were compared and all preserved.

Read-only post-deploy verification observed:

- Browser unlocked available/enabled at1.2.0; native script evaluation succeeds.
- No pending jobs, zero native errors, no UI-error events in captured state.
- All four installed manifest/UI/helper/library checksums match staged payload.
- Device-side `browser.sh check` reports Supported browser build (read-only).
- Existing framebuffer copy shows Home and footer intact after reload, captured
  locally as `.cache/browser-downloads/post-deploy.png` (not committed).

**Not verified:** More-button click, browser launch/Upstart job behavior, About
page appearance/routing, and actual unsupported-file downloads. Activation and
checksums alone do not establish these. User interaction or fresh explicit UI/
test-write permission is needed for that verification.

Rollback with permission: close extension-owned browser if running, disable
browser-downloads/apply, remove its new payload/links, or restore fresh links/state
backup. No stock browser or Pillow files were modified. Reboot removes runtime
job/RAM patch but persistent installed package remains.

## User-observed launch failure: legacy Upstart (local fix pending deployment)

User clicked the option and asked to inspect the error screen. Read-only
framebuffer confirms `initctl: Unknown job: kppmods-browser-downloads` on the
extension's failure route. Runtime command event has exitCode1 with the same
stderr. The generated job exists but is not registered. `/var/log/messages`
records `/etc/init/kppmods-browser-downloads.conf:3: Unknown stanza`.
`initctl version` reports **Upstart0.6.6**. Line3 is `setuid framework`;
line4 is `setgid javausers`. These stanzas are unsupported by this Upstart.
This is the observed root cause, not a failed browser memory patch: no browser
was launched. Earlier clean runtime status did not validate generated job syntax.

Correction **1.2.1**, nested code commit **3a232fe**: remove both unsupported
stanzas and use stock-style `su framework -c`, setting LD_PRELOAD inside the
post-switch shell. Add a read-only `job` helper operation to emit generated job
text for local verification. `tools/check-browser-job.py` checks legacy header
stanzas/shell syntax and executes a substituted fixture through a fake su that
clears inherited environment, proving the browser receives the preload after
the user switch. Test passed, along with More/KPM regression, formatting, diff
check and Bootlin/Node24 rebuild. Native library unchanged; GLIBC ceiling2.34.

No device writes or UI input were performed during this investigation. The
correction is staged locally and requires explicit permission for fresh backup,
deployment and runtime reload. Browser/About/download verification remains
pending after that. Existing deployment backup remains the rollback reference.

Failure evidence: `.cache/browser-downloads/launch-error.png` and
`launch-error-state.json`. The reusable verify helper overwrote its prior
`post-deploy.png` with this error capture; the original Home image was observed
earlier but is no longer retained at that cache path. No screenshots committed.

## 1.3.0: stock appmgrd launch with a guarded login hook (deployed, verified)

User report after 1.2.1: tapping More → Web browser / **Open browser** showed
nothing at all. Read-only inspection found the launcher working as designed but
the browser invisible:

- `initctl status kppmods-browser-downloads` → `start/running`, three
  `kindle_browser` processes, `ChromiumBrowser` memory logs every 2 s;
- `xwininfo -root -tree` contained no browser window, and `/dev/fb0` showed Home;
- `/usr/bin/browser` starts `/usr/bin/chromium/kindle_browser` with fixed flags
  and **no URL**, and `appreg.db` launches the app as `/usr/bin/browser -j`.

Root cause: Chromium's Kindle build only creates its window/chrome after AppMgr
hands it a URL. Binary strings `BrowserActionHandler:::onAppmgrGo: received url
to load from AppMgr` and `no URL passed from AppMgr`, plus the window title
`L:A_N:application_PC:TS_ID:com.lab126.browser_WT:true`, show that the visible
browser is part of the managed app start. Directly spawning Chromium bypasses
that handshake, so the process runs headless forever. The private Upstart job was
never able to produce the app-manager launch, even after 1.2.1 fixed its syntax.

Verified working launch (device, 2026-11-20 23:12): as `framework`,
`lipc-set-prop com.lab126.appmgrd start app://com.lab126.browser` created the
viewable browser window (`1860x2264+0+216`) and switched KPPMainApp to the
`KPP-SLATE-BROWSER` view with the stock start page. Issuing the same start while
running keeps the same pids; `lipc-set-prop com.lab126.appmgrd stop
com.lab126.browser` closes it (rc 0 also when nothing runs). The `close` property
does not exist (`lipcErrNoSuchProperty`); `stop` is correct.

Preload path: appmgrd runs the browser as root and the script re-runs itself via
`su - framework /usr/bin/browser`, a login shell that reads `/etc/profile` and
`$HOME/.profile` (`HOME=/tmp/framework`; observed `OPKG_CONF_DIR` from the SDK
env in the browser environment). 1.3.0 installs a marked block in
`/tmp/framework/.profile`:

- guard on `/proc/$$/cmdline` containing `/usr/bin/browser` (observed login
  cmdline `-sh /usr/bin/browser`), so other framework logins are untouched;
- guard on `browser.sh check` (complete browser SHA-256 + native library), so a
  future build launches unpatched instead of aborting;
- rewritten by `prepare` on every runtime activation and explicit launch;
  removed on extension dispose. `/tmp` clears on reboot; activation reinstalls.

Because the hook is on the login rather than on the More button, stock browser
entry points (for example links inside books) are patched as well. The More hook
kept its tested row replacement and now calls the same app-manager start. The
1.2.x "close the current browser first" restriction and the entire Upstart job
(`setuid`/`setgid`, `/var/run/kppmods-upstart`, `initctl`) are gone.

Code commit: nested `kppmods` **d90612d**, version **1.3.0**. Tests:
`tools/check-browser-launch.py` replaces `check-browser-job.py` and covers
idempotent block rewriting, preserved profile content, positive/negative cmdline
matching, build-hash fallback, exact app-manager start/stop commands and failure
reporting. `tools/check-browser-unlocked.cjs`, Prettier, `git diff --check`,
`sh -n` and the Bootlin/Node 24 build passed. Native library unchanged (max GLIBC
2.34, ARM hard-float).

Observed deployment evidence (2026-11-20 23:26):

- PC backup `backups/kindle-browser-unlocked-1.3.0-20261120-232648.tgz`
  (installed payload, links, state, old job conf, probe profile) and device
  backup `/mnt/us/.eink-sdk-backup-browser-unlocked-1.3.0-20261120-232648`.
- After reload: version 1.3.0 in both installed and runtime manifests, the four
  payload checksums match, all `errors` are 0, `pending_jobs` empty, the stale
  job conf is gone (`initctl: Unknown job`).
- `/tmp/framework/.profile` contains the guarded block with the new runtime path;
  a simulated browser login exports `LD_PRELOAD`, a plain login does not.
- `browser.sh start` (runtime root) launched the visible stock browser; the main
  pid carried `LD_PRELOAD`, `/proc/<pid>/mem` at base+`0x3d6b8` read
  `00 bf 20 68`, and the library logged "File extension allowlist removed in
  memory". `browser.sh stop` closed it; `start` reopened it.

Limitations: an actual unsupported-extension download was **not** exercised (it
writes a file and needs a suitable page); About routing was unchanged and not
re-clicked. This Kindle reports firmware **5.20.1.0.2** although older notes say
5.20.0.1; the browser SHA-256/build ID are unchanged, so the patch target and
guard still apply. The hook requires activation after reboot; if activation is
skipped, stock launches remain unpatched until it runs. A stale runtime path in
the hook fails `check` and degrades to an unpatched browser.

Rollback: restore the backups above, remove the preload block from
`/tmp/framework/.profile` (`browser.sh remove`), and reload the runtime. Closing
the browser removes the RAM patch; no stock file was changed.

Cached artifacts (not committed): `.cache/browser-downloads/stock-launch.png`
(stock launch), `deployed.png` (1.3.0 browser), `now.png` (pre-fix Home),
`step*.sh`, `verify-1.3.0*.sh`, `deploy-1.3.0.sh`.

## 1.5.0: stock About pop-up with the added line (deployed, verified)

User asked to drop the extension's own About page and keep the **normal stock
pop-up with its original text**, appending `Fuck amazon - patched` at the end.

Investigation and failed approaches:

- The browser requests the dialog with an alert id only; the body text is built
  by Pillow. `customStrings` in that request only substitutes `{matchStr}`
  placeholders, and `pillow.aboutBrowserAlertText` contains none, so the payload
  cannot add text. There is no generic "dialog with arbitrary text" LIPC
  property; `customDialog` selects named dialogs from `DefaultConfiguration`.
- 1.3.x replaced the dialog with a footer-hidden KPP page; that is what the user
  wanted removed.
- `pillowd` (job `pillow`) is a **separate process** from `KPPMainApp`
  (`kppmainapp`) and renders the alert window. The 1.4.0 gettext hook was
  declared under `native: {"kppmainapp": ...}`, so it never saw the dialog.
  `libKPPReactNative` (Thumb) really does call `gettext@plt`, and `App` calls
  `initI18N('pillow')` (the gettext domain). Moving the preload to the `pillow`
  job fixes it.
- The kppmods runtime only publishes job environments for
  `framework`, `webreader`, `statusbar` and `kppmainapp`; `pillow` is not
  managed. A manifest `native: {"pillow": ...}` entry is therefore ignored.
- Temporary experiment: patching `/app/KPPPillow-2.0/locale/en/LC_MESSAGES/pillow.mo`
  (rootfs) with a locally generated MO and restarting pillowd did append the
  line (dialog grew from 459 to 545 px). It proved pillowd reads that catalogue,
  then the stock file was restored (SHA-256 `83ad4fa7...`) and the approach was
  dropped to avoid rootfs writes.
- Upstart 0.6.6 `initctl restart pillow` **keeps the old job environment**.
  Stop then start is required (the kppmods runtime does the same for its jobs).
- A detached (`setsid`) restart is killed when the action command exits, so the
  stop/start runs synchronously inside `browser.sh`; pillow is a separate
  process, so the broker is unaffected.

Final implementation (version 1.5.0, no rootfs writes):

- New `lib/libkppmods-browser-about.so` interposes `gettext`/`ngettext` and
  returns the stock translation plus `\n\nFuck amazon - patched` only for
  `pillow.aboutBrowserAlertText`. Results are cached by translated text so the
  returned pointers stay valid; other strings pass through.
- `browser.sh prepare` adds a marked `env LD_PRELOAD="...about.so"` to the RAM
  overlay `/var/run/kppmods-upstart/pillow.conf`, reloads configuration, and
  stop/starts pillow only when that file changed. `remove` strips the block and
  does the same. The manifest no longer declares a `native` preload.
- Commits: `kppmods` **13d3d67**, **9c0508a**, **0817329**.

Observed device evidence (2026-11-21 07:00-07:06):

- `pillowd` maps `.../runtime.5bl8We/.../libkppmods-browser-about.so`; the conf
  and `/tmp/framework/.profile` point at the active runtime; zero native errors,
  no pending jobs.
- `xwd` capture (`about-on-dialog.png`) shows the stock "About browser" dialog,
  the original body text, `Fuck amazon - patched` and the stock Ok button.
- `browser.sh remove` removed both hooks and stop/started pillow: the same
  capture then shows the stock text only (459 px). `prepare` restored it
  (545 px). The alert was dismissed afterwards.
- Backups: `backups/kindle-browser-unlocked-1.5.0-20261121-070344.tgz` and
  `/mnt/us/.eink-sdk-backup-browser-unlocked-1.5.0-20261121-070344` (the earlier
  1.5.0 deploy runs created their own timestamped pairs).

Limits: the dialog was raised with the same LIPC alert the browser sends, not by
pressing the physical ⋮ menu. The preload lives in RAM, so a reboot needs the
extension activation (which writes the overlay and stop/starts pillow once) to
reapply it; disabling restores the stock text. The firmware's Pillow catalogue
is untouched.

Cached artifacts (not committed): `about15b.png`, `about15c-dialog.png`,
`about-on-dialog.png`, `about-off-dialog.png`, `about-*.xwd`, `patch-mo.py`,
`pillow-en.mo`, `pillow-en-patched.mo`, `roots*.xwd`.


