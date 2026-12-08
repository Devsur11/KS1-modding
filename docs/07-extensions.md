# 7. Extensions

Extensions are packages under `kppmods/extensions/`. Each has a
`manifest.json` (id, version, UI entry, settings, native modules) and registers
its contributions through the `ui-host` package.

## 7.1 Built extensions

These 16 are in `kppmods/release.json` and appear in the payload.

| ID | Version | Kind | What it does | Extra prerequisites |
| --- | --- | --- | --- | --- |
| `ui-host` | 2.0.0-r23 | UI runtime | Hosts extension tabs/settings; ships the React toolkit | Stock `KPPMainApp` + Hermes bundle |
| `launcher` | 2.0.0-r23 | UI | Apps tab and tab metadata; optional Library replacement | — |
| `mod-manager` | 2.0.0-r23 | UI | Settings → Extensions manager (enable/disable/apply) | — |
| `kindle-package-manager` | 1.4.4 | UI | Browse/install/remove KPM packages and repositories | Provided by the jailbreak |
| `custom-icons` | 2.0.0-r23 | UI | SVG icon set used by launcher/quick settings | — |
| `quick-settings` | 2.0.0-r23 | UI | Quick Settings buttons; default Apps shortcut | `launcher`, `custom-icons` |
| `quick-tools` | 1.0.0 | UI + actions | SSH toggle and Reload UI buttons | KOReader dropbear + authorized_keys for SSH |
| `system-tools` | 2.0.0-r23 | UI + actions | Library and Settings shortcuts | App Launcher (enabled by default) |
| `org.kppmods.statusbar` | 2.0.0-r23 | Native | Status-bar host module (`statusbar` process) | Firmware symbols |
| `status-items` | 2.0.0-r23 | UI | Adds status-bar items (Apps shortcut) | `org.kppmods.statusbar`, `launcher` |
| `fake-registration` | 2.0.0-r23 | Native | Answers registration queries locally | Disabled by default |
| `antidox` | 2.0.0-r23 | UI | Hides owner/device/Wi-Fi identifiers until pressed | — |
| `hide-help` | 2.0.0-r23 | UI | Removes Help entries | — |
| `hide-legal` | 2.0.0-r23 | UI | Removes Legal/Regulatory entries | — |
| `scribe-toolkit` | 2.0.0 | UI + native | Carafe navigation, Quick notes, Workspace, stylus keyboard, 2026 feature toggles | Firmware symbols; optional assets/account |
| `browser-downloads` | 1.6.0 | UI + action | Stock Chromium with the download allowlist patched in memory | `/usr/bin/chromium/kindle_browser`, matching build |

## 7.2 Enable, disable, reload

A fresh deploy enables App Launcher, Scribe Toolkit, Kindle Package Manager,
Kindle Tools and Browser Unlocked, plus the required `ui-host` and `mod-manager`.
Everything else starts disabled. This set is defined by the repository, not by
a user setting; change it after the first start with Settings → Extensions or
the commands below. Existing installs keep their saved switches; `kppmod apply`
replaces them explicitly.

Use Settings → Extensions, or:

```sh
. /var/local/kindle-opkg/env
kppmod list
kppmod enable <id>
kppmod disable <id>
kppmod reload <id>
```

To replace the whole disabled set at once:

```sh
bash scripts/device/kindle-ssh.sh '. /var/local/kindle-opkg/env; kppmod apply "[\"launcher\",\"quick-tools\"]"'
```

`enable` also enables dependencies from the manifest's `needs` list. Disabling
a dependency disables its dependents.

**Success:** `kppmod list` marks the expected entries enabled, and Settings →
Extensions shows the same switches.

## 7.3 Settings

Settings live in `/mnt/us/.eink-sdk/var/lib/kppmods/`. They survive upgrades
and reboots. `scribe-toolkit` additionally mirrors its settings to
`/mnt/us/scribe-toolkit-settings.json` for the native preloads, and writes the
stock KFT toggle files.

Removing settings is a manual reset: back up first, then delete the relevant
package state under `var/lib/kppmods` and re-activate.

## 7.4 Scribe Toolkit

One page, **Settings → Mods → Scribe Toolkit**, with 32 toggles. Defaults that
are on: Carafe navigation, Home Quick notes, Workspace folders, stylus
keyboard, Recently added x, Home ads, Kindle+ promotions. The rest are
opt-in and marked experimental where relevant.

Dependencies and assets:

| Feature | Needs |
| --- | --- |
| Carafe navigation | Three `/var/local` flags plus the library-rearch weblab or the RAM patch |
| Home Quick notes | Stock LaunchPad discovery (`homeLaunchpadGate`); logs a warning and leaves the rest working if absent |
| New notebook templates/flow | Home Quick notes enabled for the notebook rearchitecture |
| Notebook migration | One-way; back up `ksdk.content.db*` and `ksdk.asset.db*` first |
| AI handwriting | `/mnt/us/hw_fonts.f32bin`, `/mnt/us/hw_fonts_print.f32bin` (copied to `/app/refine/` with `mntroot rw`) |
| Alexa assets | `Alexa_events.svg`, `Alexa_questions.svg`, `Alexa_summarize.svg` in `/mnt/us/` |
| AI search | Online, signed-in device for server paths |
| Workspace/Library FastSync | Experimental; may change sync behavior |

Native modules: `libkppmods-scribe-toolkit-quick-notes.so`,
`-carafe-ram.so`, `-extras.so` (KPP), plus `-stylus-keyboard.so` (`kb`) and the
`quickstepd` shim started by `scripts/apply-swipe-up.sh`.

If an individual toggle fails, the rest of the toolkit keeps working; check
`kppmod status` and the runtime log.

## 7.5 Browser unlocked

- Requires `/usr/bin/chromium/kindle_browser`.
- Patches the download extension allowlist in memory and keeps a guarded
  `/tmp/framework/.profile` hook.
- Verifies the browser build ID and a byte signature; a different firmware
  build refuses to patch rather than corrupting the process.
- The action runs as `root`; the UI entry replaces the stock browser route.

## 7.6 Kindle Package Manager

The jailbreak installs Kindle Package Manager (`/var/local/kmc/bin/kpm`) and
`sqlite3`; there is no separate install step here. The extension's
`requiresExecutables` gate checks both. If the entry is unavailable, verify the
two paths still exist and re-run the jailbreak if they are missing. This
workspace does not bundle KPM itself.

## 7.7 Quick tools

- **Reload UI** calls `kppmod` reload; always available.
- **SSH** starts/stops KOReader's dropbear server:
  - binary `/mnt/us/koreader/dropbear`
  - key file `/mnt/us/koreader/settings/SSH/authorized_keys`
  - host keys in the same directory
  - default port 2222 (the extension's own `sshPort` setting, not `.env`)
- If KOReader's SSH server is how you reach the device, set `KINDLE_PORT=2222`
  in `.env`. USBnet setups also commonly use 2222; stock/ordinary SSH uses 22.
  The extension's `sshPort` setting controls the server it starts; the two
  values are related but configured separately.
- A stock Kindle has no dropbear; without KOReader the SSH button cannot work.
  The fallback path tries system dropbear if present (emulator), not stock
  firmware.

**Success:** the Quick Settings SSH button starts the server and a login with
KOReader's authorized key succeeds; Reload UI restarts KPP.

## 7.8 Status bar

`org.kppmods.statusbar` is a native module loaded into the `statusbar` process.
`status-items` contributes the visible items. Both are firmware-specific; if
the statusbar module fails, the rest of the UI is unaffected.

## 7.9 Fake registration

Overrides local registration queries only. It does not create an Amazon
account, provide credentials, or make server-backed features work. It is
disabled by default on a new runtime configuration; enable it only if a local
gate requires a registration value.

## 7.10 EPUB

`kppmods/extensions/epub/` is not a normal UI extension and is not in
`release.json`:

- `manifest.json` declares native libraries for `kppmainapp` and `webreader`.
- `epub.install` registers the EPUB MIME type and extractor.
- `prepare.sh` requires the stock CCAT bridge `/usr/lib/ccat/libEBridge.so`
  and runs `/usr/bin/register`.
- `packaging/stage.py` and the postinst/prerm scripts form its own package
  flow.

Deploying the standard payload does not install it. Treat it as a separate
package and read its `packaging/` scripts before installing.

## 7.11 Firmware matching

Native extensions patch symbols and offsets from the 5.20.3 firmware:

- `fake-registration`, `org.kppmods.statusbar`, `epub`
- `scribe-toolkit` (four native modules)
- `browser-downloads` (build ID + digest)

If the device runs a different build, these are the first to fail. UI-only
extensions (launcher, quick settings, hide-*, antidox, system tools) are
unaffected. Check `kppmod status` after every firmware change and use the
matching build.
