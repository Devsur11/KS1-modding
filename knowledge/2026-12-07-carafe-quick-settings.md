# Carafe quick settings: SSH, KPM manager, reload UI (2026-12-07)

Running notes for the emulator-only Carafe integration work. Branch:
`feature/carafe-quick-settings` in `kppmods` (root repo branch creation is
blocked by the read-only `.git` sandbox; notes live here).

## Objective

On the 5.20.3 Carafe UI in the QEMU emulator only:

1. Add an SSH toggle to the **first** quick-settings row, next to Sync.
2. Add a **KPM manager** entry to the Carafe side bar that opens the existing
   `kindle-package-manager` UI.
3. Optionally add a **Reload UI** entry to the second quick-settings row.

Constraints: no real Kindle connection/deploy (no port 2222, no device
writes); no `release.json` changes; RAM-only for the new quick-settings and
sidebar extensions; no broad libc hooks; SSH off by default and never
persistent; key-only/USB-only auth. The existing `new-navigation` flags
extension is the prerequisite for Carafe and may write its three flags in the
emulator's `/var/local`.

## Environment

- Emulator instance `scribe1-5203dl`, firmware 5.20.3, QEMU headless.
- SSH `root@127.0.0.1:4042`, key `~/eink-emulator/build/ssh/id_ed25519`.
- QMP `~/eink-emulator/machines/scribe1-5203dl/scribe1-5203dl.qmp.sock`.
- Current emulator runtime was an older build: no `new-navigation`,
  `new-navigation-ram`, `navigation-labels`, `home-quick-notes` or KPM.
- Emulator had been hibernated; `powerd` and `pillow` were restarted. Screen
  still shows the screensaver because KPP/UI has not redrawn.

## Findings so far

- `kppmod status` on the emulator: 18 packages, `quick-tools` and
  `fake-registration` present, but the Carafe navigation extensions are not.
- `host.js` in the deployed runtime was mode `0600 root:root`, so KPP (uid
  9000) logged `cannot read script` and the UI bootstrap failed. Chmod to 0755
  on the emulator; the workspace build must preserve readable modes.
- KPP 5.20.3's `kppmainapp.conf` is the Upstart job that launches
  `/app/bin/KPPMainApp` with the kppmods `LD_PRELOAD`. `initctl restart
  kppmainapp` restarts it without a reboot.
- The quick-settings data path is native (`KPPSettings` /
  `QuickSettingsDataProvider`), but the visible panel is the React Native
  `settingsWindow` (module 2773) and the `widgetRow` component (module 2782).
  `widgetRow.render()` calls `renderAirplane`, `renderBluetooth`,
  `renderDarkMode`, `renderOrientationLock`, `renderSync`, `renderSettings`,
  `renderKPPDebugMenu`, `renderK4K`, `renderSS`. The row is a flex-wrap `View`,
  so the first/second row is a layout result, not an explicit array split.
- The generic widget view is module 2784 and expects `widgetName`,
  `widgetText`, `widgetStatus`, `widgetStyle`, `onWidgetPress`,
  `is2xScalingSupported`; its icon comes from `WidgetMap[widgetName][status]`.
  The existing `quick-settings` adapter can inject into this API.
- Carafe's vertical sidebar is module 2827. Its default export is a function
  component (`kpp-sidebar`, `collapsedNavSection`, `sidebarConnections`) and
  renders the profile, Home, Library, Workspace, Store and Settings nav
  buttons. The main app reads `module.default` at render time, so wrapping
  that property is a viable RAM-only hook.
- A new `carafeSidebar` signature was added to `tools/hermes/signatures.py`,
  `tables.inc` was regenerated, and the resolver confirms
  `carafeSidebar: 2827` on the 5.20.3 bundle.
- `quick-tools` now marks SSH `slot: "afterSync"` and Reload UI
  `slot: "end"`. The adapter wraps `renderSync`/`renderSS` for Carafe and
  keeps the old append path for older firmware.
- `kindle-package-manager` now uses title `KPM manager`, `footer: true`, and
  wraps the Carafe sidebar default export to add a KPM nav button that opens
  `KPP_MOD_KINDLE_PACKAGE_MANAGER_MANAGER`.
- The emulator has no `/var/local/kmc/bin/kpm`; the KPM package is therefore
  unavailable. A stub executable is needed only to let the extension activate
  and render its UI on the emulator. The real Kindle already has KPM.
- Emulator boot recovery: a guest `reboot` left the UI wedged and a cold QEMU
  boot then deadlocked in the emulator-only guest override
  `/etc/init/qemu-usb-network.conf`. Its script calls
  `initctl emit qemu_usb_network_ready` without `--no-wait` from inside a task;
  Upstart waits for the task while the task waits for the event, so
  `filesystems_setup`/`system_setup` never complete. The stock helper
  `/etc/upstart/functions:f_emit` uses `initctl emit --no-wait`.
  Workaround: remount `/` rw, patch both copies of the override to
  `initctl emit --no-wait qemu_usb_network_ready`, remount ro, then power-cycle
  QEMU. The machine overlay was also reset to its prepared image after the
  partial boot left `appmgrd`/`deviced` in a binder crash loop.

## Plan / next steps

1. Wait for the 5.20.3 emulator UI after the recovery reboot (15-20 min), then
   activate the runtime and deploy the new build.
2. Create the emulator-only KPM stub at `/var/local/kmc/bin/kpm` so the KPM
   extension activates; enable `new-navigation`, `new-navigation-ram`,
   `fake-registration`, `quick-tools` and `kindle-package-manager`.
3. Verify the SSH widget sits next to Sync, the Reload UI widget is in the
   second row, and the KPM manager button appears in the Carafe sidebar.
4. Record screenshots and runtime logs; keep everything RAM-only apart from
   the expected three Carafe flags and the emulator test stub.

## Test status (2026-12-07)

- The reset prepared image boots to the Carafe Home. The sidebar, Home title,
  quick-settings grid icon and fake-registration Home all rendered.
- The runtime was deployed with `fake-registration`, `new-navigation`,
  `new-navigation-ram`, `quick-tools`, `home-quick-notes` and the KPM stub.
  Native status shows `fake-registration`, `home-quick-notes`,
  `new-navigation-ram` and `statusbar` active with zero errors.
- The three Carafe flags were written (`T1T1T1`, framework:javauser, 0664) and
  KPP reports `UcmContentController: IsLibraryRearchitectureEnabled = 1`.
- The first swipe down from the top edge opens the Carafe **navigation tour**
  ("Navigating your Kindle", 1/3, Next), not the quick-settings panel. The tour
  is a native `KPPDialog`/overlay that did not accept QMP touch taps at the
  Next button; it survived `pillow` and KPP restarts. `chromeVersionOnLastBoot`
  was changed from 0 to 2 but the tour still appeared.
- The tour is driven by `TutorialFrameworkModule` /
  `TutorialDataProvider.checkAndInvokeTutorialIfRequired` and the
  `homeapp.tutorial.navigating.*` resources. The `dcd`
  `tutorial.jits.per.session` property was set to 0 in the emulator's
  `appreg.db`/`sysreg.db` as a test-only workaround, but the KPP app still
  came back blank after the restart, so the workaround was not validated.
- The KPM extension was disabled during isolation because a KPP crash report
  (`core_stackwalk`, pid 17111) appeared after the Home/sidebar rendered. The
  crash is not yet attributed; the quick-settings adapter and the KPM sidebar
  wrapper are the two new JS hooks to bisect. With KPM disabled, KPP restarted
  but the Home content later blanked after a `pillow` restart. A later KPP
  restart (pid 27444) had zero native errors and logged `ChromeV2` plus
  `TutorialFrameworkModule`, but never drew the Home content; only the top
  status bar and chevron were visible.
- The blank/failed KPP is not caused by the new JS extensions alone. With
  `quick-tools`, `kindle-package-manager`, `home-quick-notes` and
  `new-navigation-ram` all disabled (only `fake-registration` active), KPP
  still failed to draw the Home. Its own `NativeThreadFreezeDetection` killed
  the process after ten minutes: the main native thread was stuck in
  `NativeMethod:UIManager:manageChildren` / `CollectWidgetInfo` /
  `QuickSettingsDataProvider:isVoiceViewActive`, and `WidgetizationUtils`
  reported `Widget query did not complete within 5000ms`. The appmgrd
  `Application Error` dialog is a stale overlay from those failed launches.
- The guest image was reset again to its prepared state after the repeated
  KPP freezes, to get a clean baseline before re-testing the extensions.
- Not yet verified visually: SSH toggle next to Sync, Reload UI in row 2, KPM
  manager sidebar button, and SSH on/off behavior.

## Commits

- `d1b3578` Add Carafe quick-settings slots for extension widgets
- `2614451` Add KPM manager entry to the Carafe sidebar
- `df21957` Resolve the Carafe sidebar module by signature

Root-repo commit is blocked by the read-only `.git` sandbox; this note is
updated in the working tree.

## Real Kindle deploy (2026-12-07)

Deployed build `20261207-064136` to the real Scribe 1 (firmware 5.20.3,
`root@<kindle-ip>:2222`, key `~/.ssh/id_ed25519_kindle`) with no reboot.
Backup: `backups/kindle-backup-20261207-064136.tgz` (plus device-side
`/mnt/us/.eink-sdk-backup-20261207-064136`).

Post-deploy `kppmod status`:

- runtime `runtime.qwelab`, `pending_jobs []`, native `errors: 0`;
- `script evaluated` for `ui-host`, `quick-tools`, `kindle-package-manager`,
  `new-navigation`, `new-navigation-ram`, `home-quick-notes` and the rest;
- `carafeSidebar` resolved to module `2827`;
- `quick-tools` and `kindle-package-manager` are active, so the quick-settings
  SSH/Reload widgets and the KPM sidebar entry are installed in RAM.

The real device still has the three Carafe flags and KPM installed. The user
is testing the visible UI; no device reboot was performed.

## Failed approaches

- QMP `input-send-event` key: no input handler for key events on this machine.
- `powerd wakeUp`: property does not exist in 5.20.3; `powerd state` is
  `active` after restart but the framebuffer still shows the screensaver.

## Wrong component target (2026-12-07, emulator 5.20.3)

The first real-device test of build `20261207-064136` reported "nothing
changed". Static inspection of the 5.20.3 bundle explains it: the adapters
patched the wrong Carafe surfaces.

- The Carafe quick-settings panel is module **2815**
  (`QuickActionsWindow`). Its render composes four children: header
  (2816), toggles (2821), sliders, shortcuts (2825).
- The old adapter patched `widgetRow.renderSync` / `renderSS` (module 2782,
  classic flat row). Carafe never calls those, so the extension widgets were
  installed but never rendered.
- Quick-settings toggles are module **2821**: a `createClass` component that
  renders `View testID="quickactions.toggles"` with stock children
  airplane/bluetooth/nightmode/orientationLock/sync (sync last). Wrapping the
  prototype `render` and appending into that View puts an item after Sync.
- Shortcuts are module **2825**, exported through `React.memo`. The parent
  reads `.default.type` during render, so replacing `exported.type` with a
  wrapper that calls the original function and appends to
  `View testID="quickactions.shortcuts"` works without replacing the memo.
- The Carafe sidebar is module **2827**, but `default` is a **memo object**,
  not a function. The previous KPM wrapper called `Original(props)` where
  `Original` was the memo object, which throws. The wrapper must unwrap
  `exported.type`. Its collapsed nav group is
  `testID="kpp-sidebar-nav-group"` and the stock children are NavButton
  elements with `iconType`/`onPress`, so cloning one as the template is valid.

New signatures (all verified unique against the decompiled bundle with a
per-module string-set scan):

- `carafeQuickActionsWindow`: `quickactions.window.content`,
  `quickactions.window.scrollview`, `quickactions.divider.slider-top` → 2815
- `carafeQuickActionsToggles`: `quickactions.toggles`, `quickactions.toggle.`,
  `settings.quickactions.toggle.inProgress` → 2821
- `carafeQuickActionsShortcuts`: `quickactions.shortcuts`,
  `settings.quickactions.shortcut.`, `KPP_AMAZON_KIDS` → 2825
- existing `carafeSidebar`: `collapsedNavSection`, `collapsedTopSection`,
  `sidebarConnections` → 2827

The qualified quick-tools slots were already `afterSync` (SSH) and `end`
(Reload UI); they now map to the toggles and shortcuts rows respectively.
The KPM sidebar wrapper now handles both plain function exports and memo
objects, and restores the original on dispose.

Emulator input note: `touch` is a one-shot Upstart task; `stop/waiting` is
normal. The `powerd` LIPC properties time out while it is wedged; restarting
`powerd` and tapping the screen wakes the framebuffer. Do not reset the guest
for a blank screen before checking this.

## KPM sidebar: expanded mode and rail inset (2026-12-07)

Real-device report against KPM 1.2.0: the **KPM manager** entry appeared after
the last option in the collapsed Carafe rail, but vanished when the rail was
expanded. Opening the manager also replaced/hid the rail instead of keeping it
visible.

Root cause in the 5.20.3 bundle (`KPPMainApp-5203.js`):

- The collapsed rail renders one `View testID="kpp-sidebar-nav-group"` whose
  direct children are the Home/Library/Workspace/Store `NavButton` elements.
- The expanded rail is a different tree. Its `expandedNavSection` `View` has no
  testID; the buttons are direct/`Fragment` children with testIDs
  `kpp-sidebar-expanded-nav-home`, `...-library`, `...-workspace`,
  `...-store`. The 1.2.0 wrapper only looked for `*-nav-group`, so only the
  collapsed tree was patched.
- The shell's `shouldShowNavRail()` and `shouldReserveNavRailGutter()` both call
  the exported `isNavRailTab()` (module 2859). Stock returns true only for
  Home, Library, Notebook/workspace, Store and Kids Store. The
  `KPP_MOD_KINDLE_PACKAGE_MANAGER_MANAGER` route was false, so the rail window
  was rendered with `hide`, and the page received no `NAV_RAIL_GUTTER_WIDTH`
  (64 px) inset. The page therefore occupied the rail area.

Fix in KPM 1.3.0:

- Detect the expanded nav section by its direct `kpp-sidebar-expanded-nav-*`
  children, clone an expanded nav button (`expanded: true`,
  `contentAlignment: 'left'`) and append it with a cloned `navItemSpacer`.
  Collapsed injection is unchanged.
- Add a `carafeViewHost` signature (`HomeAndLibraryView`, `kpp_inner`,
  `navRailInsetRow`) which resolves uniquely to module 2859, and wrap the
  module's exported `isNavRailTab` so the KPM route answers true. The shell
  reads that property at call time, so the rail stays visible and the stock
  window host reserves the 64 px gutter. Disposal restores both the sidebar
  export and the predicate.

Validation so far: lint/Prettier pass; `tools/check-kindle-package-manager.cjs`
now covers collapsed injection, expanded injection (including spacer), route
selection and predicate patch/restore; the kindlehf build succeeds with
`carafeViewHost` in the generated tables.

Deployed 2026-12-07 16:43 as KPM 1.3.0, runtime `runtime.eVIQF0`, backup
`backups/kindle-backup-20261207-164352.tgz`. `kppmod status` reports KPM 1.3.0,
`carafeViewHost: 2859`, native errors 0. A read-only framebuffer capture shows
the expanded rail, the **KPM manager** entry selected after Store, and the KPM
page to the right of the rail.

### Spacing follow-up (KPM 1.3.1)

The collapsed nav tree also separates its items with `navItemSpacer` Views
(Home, [spacer, Library], spacer, Workspace, [spacer, Store]); 1.3.0 appended
the KPM button directly and it sat too close to Store. 1.3.1 clones the stock
spacer before the KPM button in both layouts, preserving the 12 px rhythm. The
KPM check script now includes a spacer in its collapsed fixture and asserts the
cloned spacer precedes the entry.

Deployed 2026-12-07 16:51 as KPM 1.3.1, runtime `runtime.69oF0Y`, backup
`backups/kindle-backup-20261207-165103.tgz`. Status: KPM 1.3.1,
`carafeViewHost: 2859`, native errors 0. A read-only framebuffer capture of the
collapsed rail after reload measured icon centers 107-108 px apart for
Library→Workspace, Workspace→Store and Store→KPM, matching the stock spacing.
The user had already confirmed the 1.3.0 behavior ("it works") before requesting
this spacing adjustment.

## KPM 1.4.0 layout and icon (2026-12-07)

Three follow-up UI requests:

- **Icon.** The Carafe `KPPIconTab` only accepts the stock `iconType` value and
  allowlists its props (`iconType`, `label`, `onPress`, `style`, ...); it has no
  custom image/URI prop. The stock icon registry does include `grid`, so 1.4.0
  uses that instead of `settings`. A truly custom asset would need a new icon
  type patched into the stock icon component/asset map.
- **Centring.** A read-only capture of the KPM page measured the body at
  x=158..1702 px (centre ~930) while the visible area right of the 120 px
  collapsed rail centres at ~996. The page is laid out across the full window
  and only the rail overlays it, so `centeredContent(width, railInset)` now
  shifts the body right by `railInset / 2` (32 dp for the 64 dp rail) while
  keeping the same body width. `activate` passes `railInset=64` when the
  `carafeSidebar` module resolves, otherwise 0.
- **Cards and height.** Result cards are wrapped in a `resultsGrid`
  (`flexDirection: row`, `flexWrap: wrap`, `justifyContent: space-between`) and
  each card gets `width: '48.5%'`; padding and natural content height are
  unchanged. The large top padding is removed (`content.paddingTop: 0`,
  `header.paddingTop: 0`) and the header/nav gaps are reduced, so the page
  starts near the top of the content area.

Local validation: Prettier/ESLint and `tools/check-kindle-package-manager.cjs`
pass; the test now checks the rail shift and the `grid` icon.

Deployed 1.4.0 at 17:10; the read-only capture shows the grid icon, a
right-shifted body (panel centre ~1014 px vs visible-area centre ~996), the
title near the content top, and two result cards per row. The remaining top
gap was the stock empty top nav bar, not KPM padding.

**1.4.1 / top-bar title.** The first attempt set `viewHasOwnChrome` to skip
the empty bar, but that removes the bar entirely. 1.4.1 reverted it, removed
the duplicated in-page title/subtitle block, and kept the bar.

1.4.1 deployed but the title stayed blank: `useChromeConfiguration` writes
through `ReactKindleChrome`, which does not drive the stock KPP top bar in this
process. 1.4.2 calls the stock
`NativeModules.KPPChromeConfigurationModule.configureChrome` directly with
`appId` = the KPM route, `source: 'com.lab126.KPPMainApp'`,
`topNavBar: {template: 'root', title: 'Kindle package manager',
quickActions: [], buttons: []}`, an empty `systemMenu` and
`bottomChromeConfig: {hideBottomChrome: false}`. The route is computed before
the tab is registered so the screen receives it. 1.4.2 deployed; the title
still stayed blank. `/var/log/messages` shows the `configureChrome` task
running but the provider logs `Screen not found in profile config:
KPP_MOD_KINDLE_PACKAGE_MANAGER_MANAGER` and `No provider configurations found`.
1.4.3 used `appId: 'KPP_HOME'` (a screen that exists in the profile config)
while keeping the KPM title. It deployed but the title still did not render,
and the device froze once while the KPM page was open. KPP was restarted with
`kppmod reload`; Home was verified normal. 1.4.4 removes the chrome override
entirely so it cannot affect the global chrome or cause another freeze. The
page remains titleless; the sidebar/footer still label it KPM manager. The
remaining way to get a top-bar title would require adding the custom route to
the native chrome profile config, which is a firmware/resource change and was
not pursued.

Code commit: `bfbe598` (KPM sidebar/layout/cleanup, 1.4.4). The Carafe
quick-settings adapter and its `signatures.py`/`tables.inc` entries were
committed later as `897130d`. Knowledge commit: `38b1514`.

## Carafe SSH toggle fix (2026-12-07, real device)

The SSH control never appeared in the Carafe quick-actions panel even though
the adapter was installed (the deployed `host.js` contains the toggles patch,
`kppmod status` shows `carafeQuickActionsToggles: 2821` and
`carafeQuickActionsShortcuts: 2825`, and `quick-tools` is active). The bug was
in the appended controls, not the hook.

Decompiled reference (`KPPMainApp.js.hbc`, module 2821/function 31005):
`QuickActionsToggles.render` returns
`View testID="quickactions.toggles"` with
`style: [styles.container, {paddingHorizontal: layout.togglePaddingHorizontal,
height: sizes.toggleContainerHeight}]`. `styles.container` is
`flexDirection: row`, `justifyContent: space-around`, `alignItems: center`.
The children are `WIDGETS.map(renderToggleButton)` for airplane, bluetooth,
nightmode, orientationLock and sync (sync last), so cloning the row and
appending one more child is a valid insertion point. `getScaledSizes` supplies
`toggleIconSize` (48/56/72 dp) and `renderToggleButton` renders the icon with
exactly that width/height.

Root cause: `CarafeToggle`/`CarafeShortcut` rejected their host element with
`typeof interactive !== 'function'`. React Native exports `Pressable` as a
`React.memo` object, so the guard was always true and both components returned
`null`. `View` is also a component object. The fix treats `Pressable || View`
as present when truthy; `React.createElement` accepts objects. The adapter now
also measures the first stock icon in the rendered toggles row
(`findIconSize`, reading the `Image` `source`/`style`) and uses that size for
the extension control, so SSH matches the stock 72 dp icons on the Scribe.

`tools/check-quick-settings.cjs` covers this: it builds a stock toggles class
with a memo-style `Pressable`, registers SSH (`slot: afterSync`) and Reload UI
(`slot: end`), renders both rows server-side, and asserts SSH is appended after
Sync at the stock icon size and that Reload UI renders in the shortcuts row.
The WiFi/Bluetooth fallback (`wifiSettings` contribution plus
`ui/adapters/wifi-settings.js`) exists but was not needed.

### Icon and crash findings (2026-12-07, real device 5.20.3)

The Carafe controls did render once the `Pressable` guard was fixed (six toggle
slots were measurable), but both icons were blank. The stock Carafe image
component (KPPImage, module 556, wrapping the core Image) only resolves the
stock app asset namespace used by its own SVGs, e.g.
`file://KPPUIComponents/internal/icons/refresh.svg`; extension asset URIs such
as `file:///var/local/kppmods/runtimes/.../assets/ssh-off.svg` draw nothing.

Three approaches were tried:

1. Custom SVG via the extension asset path: blank.
2. Custom PNG via the extension asset path: blank, no crash.
3. Inline `data:image/png;base64,...` icons: **KPP aborted with SIGABRT** when
   the quick-actions panel opened and entered a crash loop; Amazon's crash
   recovery raised the "Critical error troubleshooting" screen. Do not feed
   `data:` images to this component.
4. `carafeIcon`/`carafeIconOn` fields were also tried; the host only qualifies
   `icon`/`iconOn`, so the unqualified ids resolved to nothing and both controls
   vanished. Use the normal `icon`/`iconOn` fields.

Final approach: use stock app-asset glyphs only — the external-link glyph for
SSH (circled and filled by the adapter while the server is running) and the
stock refresh glyph for Reload UI. The shortcut wrapper also gained the stock
`paddingVertical: 4`, fixing the label/tile offset seen in the capture.

### The image component (2026-12-07, after the stock-glyph deploy)

A capture with the stock glyphs showed the SSH circle (filled, server on) and
the Reload UI tile, but no glyphs. The blank images were not a path problem:
the adapter was using `ReactNative.Image` from module 2, whose `Image` renders
nothing in this process. The stock Carafe components draw icons with **KPPImage**
(module 556, export of module 555; it wraps the core image, applies theme styles
and only allowlists `testID`, `source`, `resizeMode`, `disabled`, `style`).
A `kppImage` signature (`generateNativeBufferUri`, `kpp-image`) resolves uniquely
to 556 on the Scribe 1 bundle; the adapter now prefers that component and falls
back to `ReactNative.Image` when absent. The shortcut label uses 14 pt to match
the stock `bodyS` label instead of 11 pt.

## Verified result (2026-12-07, real device)

The deploy hit the known transient `kppmod: Could not reload runtime Upstart
configuration` after installing the payload; a manual `kppmod reload` started
the new runtime. Current state: runtime `runtime.sTRZty`, `kppImage` resolved to
556, `quick-tools` active, native errors 0. Backup
`backups/kindle-backup-20261207-185928.tgz`.

Read-only capture `kppmods/.cache/tools/final-qpanel.png` shows six toggle
slots (airplane, Bluetooth, dark mode, rotation lock, Sync, SSH) and the four
shortcut tiles with Reload UI last. SSH is the stock external-link glyph in a
filled circle because the KOReader server was running; Reload UI is the stock
refresh glyph. Label size and tile alignment match the stock shortcuts. The user
confirmed the panel works.

Code commit: `897130d`.

Incident: the inline `data:` image build put `KPPMainAppV2` into a SIGABRT crash
loop and raised Amazon's "Critical error troubleshooting" screen. The user
recovered with a device restart; `quick-tools` had been disabled first. That
build is not retained — stock app-asset glyphs are the supported path.

## Workspace cleanup (2026-12-07)

The reverse-engineering trees were removed after this work: `~/nav-analysis`
(firmware images and extracted roots), `~/quick-notes-reference`,
`~/quick-notes-native`, `~/kb-analyze`, the standalone `kindle-plus`/`kpp-5203`
analysis dumps and most `kppmods/.cache` captures (10 GB inside WSL, 1.1 GB of
Windows cache). The WSL distro now uses a sparse VHDX and was trimmed; C: free
space went from ~4.3 GB to ~12.7 GB. The emulator runner, toolchains, Node 16 and
the source/build trees were kept. The final panel capture and the framebuffer
helpers remain in `kppmods/.cache/tools/`.

The old 5.20.1 emulator instance was then removed on request: its machine
directory (`machines/scribe1-5201`), firmware profile
(`firmware/kindle-scribe-1-5201`) and base image
(`build/images/kindle-scribe-1-917cc909...qcow2`) are gone. The newer 5.20.3
instance (`machines/scribe1-5203dl`) and the shared QEMU runner remain; the WSL
tree is now 3.4 GB.

### VHDX compaction

Sparse mode did not release the deleted blocks: the VHD stayed at 32.4 GB
allocated while only 22 GB was in use, and `diskpart compact vdisk` refuses a
sparse VHD. The working sequence is:

1. `wsl --shutdown`
2. `wsl --manage FedoraLinux-44 --set-sparse false`
3. elevated diskpart:
   `select vdisk file="...\ext4.vhdx"`, `attach vdisk readonly`,
   `compact vdisk`, `detach vdisk`

That reduced the allocation to 22.98 GB and raised C: free from 14.0 GB to
23.5 GB. Leave the VHD non-sparse so diskpart can compact it again later;
`fstrim` alone does not shrink the file.

Separately, `~/.local/share/opencode/opencode.db` had grown to 10.8 GB of
session/tool-output data. It is outside this project and the environment blocks
direct access; reduce it by deleting old sessions in OpenCode, or by running
`VACUUM` while OpenCode is closed.





