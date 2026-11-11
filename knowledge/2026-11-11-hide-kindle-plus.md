# Hide Kindle+ from Home — 2026-11-11

## Result and scope

`hide-kindle-plus` version 1.0.1 removes the Kindle+ subscription announcement
between Recent items and Recommended For You. A read-only live framebuffer copy
showed that recommendations moved up into its former space; the user confirmed
the result. Recent items, recommendations and footer controls remained visible.
No native errors, UI errors or pending jobs were reported after the final reload.

The extension also filters recognized subscription promotions in the stock
campaign, banner and welcome renderers. Only the announcement pictured in this
investigation was visually verified. Unknown promotion formats pass through.

## Evidence, failed approach and root cause

Version 1.0.0 wrapped campaign, banner and welcome templates and checked their
campaign metadata. Semantic discovery resolved uniquely, the package activated,
and runtime status was clean. Nevertheless, the user's screenshot showed
“Kindle Unlimited Is Now Kindle+” and “Join Kindle+ today” still on Home.
Clean activation did not prove the relevant card was intercepted.

Read-only inspection found:

- `/var/local/cmm/home_response.json.gz`: server response identifying strategy
  `KuAnnouncementCard` and template ID `13`.
- `/var/local/cmm/home/<campaign-id>`: processed card with class
  `HomeSidekickCard`, template ID `13`, a `widgetMap` and localized text.
- Artwork `/mnt/us/system/cmm/home/ereader-announcement-card_kua_jekyll_v2.jpg`.
- A subscription action ending in `/kindle-dbs/hz/subscribe/ku`.

Firmware disassembly showed that template 13 receives a normalized `cardItem`
and reads `titleText`, `buttonText` and `imagePath`. These are different from the
campaign fields used by the original filter. The extension had neither wrapped
that renderer nor inspected its fields.

The first screenshot retrieved was an older notebook capture because `find`
order was mistaken for chronological order. Use `ls -lt /mnt/us/screenshots`
first and select the newest file explicitly. The relevant screenshot in this
run was `screenshot_2026_11_11T23_22_27+0100.png`.

## Final implementation

Code is in the separate `kppmods/` checkout:

- `extensions/hide-kindle-plus/`: manifest, filter, renderer wrappers and README.
- `tools/hermes/signatures.py`: optional semantic signatures `homeCampaign`,
  `homeBanner` and `homeAnnouncement`.
- `src/runtime/hermes/tables.inc`: regenerated native scanner metadata.
- `release.json`: extension added to the normal build.
- `tools/check-hide-kindle-plus.cjs`: filter and lifecycle regression checks.

`homeAnnouncement` matches the unique combination `Template13Container`,
`Template13Button-` and `titleText`. Do not hard-code Metro module numbers.
The matching core and extension must be deployed together because the core
discovers the new renderer. Native discovery changes require a rebuild/reload.

Version 1.0.1 wraps the template-13 export and examines its normalized promotion
fields. Other renderers retain their original field restrictions. It matches
subscription text, signup paths, localization markers and known announcement
artwork; it never searches book titles or recursively scans the whole feed.
Unmatched cards render via the original React component, preserving memoization,
hooks, context and props. Disposal restores owned exports; retained wrappers
become transparent and do not overwrite another extension's later patch.

## Local build and checks

Use Node 24 for kppmods and the existing Bootlin kindlehf toolchain. Do not edit
react-kindle, reinstall toolchains or compile with Fedora's system GCC.

From `kppmods/`:

```sh
node tools/check-hide-kindle-plus.cjs
npm run lint
python3 tools/hermes/generate-tables.py
```

Generate tables in WSL, where the hermes-dec submodule is available, and copy
the generated table back to the Windows checkout before synchronizing a build.
The Windows checkout's vendor tree may not contain those tools.

Full Windows-to-WSL build:

```powershell
wsl -d FedoraLinux-44 --exec bash /mnt/c/Users/<you>/Desktop/kindle-modding/build-kindlehf.sh --sync-from-windows
```

For incremental work, synchronize the changed sources, then run `cmake --build
--preset kindlehf` and `cmake --install build/kindlehf` in `~/kppmods`, with
`KPPMODS_TOOLCHAIN_ROOT` pointing to the existing Bootlin toolchain. Check every
ELF with `readelf -h` and `readelf -V`: this payload contained six ARM ELF files,
all requiring GLIBC <= 2.34. Tests and lint passed. Build outputs stay ignored.

## Firmware analysis without repeated device changes

Copy `/app/KPPMainApp/js/KPPMainApp.js.hbc` read-only to
`kppmods/.cache/kindle-plus/`. Copy it to WSL-native storage before parsing;
disassembling directly from `/mnt/c` was much slower due to filesystem reads.
In the WSL kppmods checkout:

```sh
python3 vendor/hermes-dec/hbc-disassembler ~/kindle-plus.hbc ~/kindle-plus.hasm
python3 tools/hermes/resolve-modules.py ~/kindle-plus.hasm --output ~/kindle-plus-modules.json
```

Keep these artifacts private and untracked. Semantic discovery must give a
unique match. String references alone do not prove that a renderer controls the
visible card: check the cache, props, callers and screen as well.

## Authorized deployment and reload

The user requires explicit permission for device writes, including backups,
deployment, activation/reload, enable/disable changes and screenshot creation.
Prior approvals are scoped to the operations approved; do not treat a request
to build or inspect as permission to deploy. Deployment needs a fresh backup.
The emulator is a last resort, at the user's request, because boot is slow.

The workspace `kindle-deploy.sh` now supports `--no-restart`: it installs payload
and links but defers runtime activation/reload. Use it if only installation was
approved. New extensions normally enable on activation, so a plain deployment
must not be described as leaving the new extension inactive.

After approval for backup, deploy and reload:

```powershell
wsl -d FedoraLinux-44 --exec bash /mnt/c/Users/<you>/Desktop/kindle-modding/kindle-deploy.sh --host <kindle-ip> --port 2222 --user root --key /mnt/c/Users/<you>/.ssh/id_ed25519_kindle --target kindlehf --dist /mnt/c/Users/<you>/Desktop/kindle-modding/kppmods/dist/kindlehf
```

Omit `--dist` to use the normal WSL `~/kppmods/dist/kindlehf` output. The example
above used a verified copy in the ignored Windows `kppmods/dist/` directory.
The script creates PC and device backups, mirrors runtime links and scriptlet
installation, activates the SDK and starts/reloads kppmods. Saved disabled
choices are preserved. Do not blindly redeploy after a reboot; the RAM runtime
may only need reactivation, with permission.

`/var/local/kindle-opkg/env` was absent in this session. Use the absolute CLI
path instead of sourcing a missing file:

```sh
/var/run/eink-sdk/usr/bin/kppmod status
/var/run/eink-sdk/usr/bin/kppmod --request state < /dev/null
```

There is no `kppmod state` command. Parse the status JSON locally to check the
extension version, discovered modules, native errors and pending jobs. Check
`ui:error` events via the `state` request. Transient startup results should be
rechecked before taking corrective action.

## Visual verification with no device-side screenshot write

Existing screenshots can be copied using SCP with `-O`. If none is current,
read the framebuffer through SSH and save it only on the PC:

```powershell
ssh -o BatchMode=yes -o ConnectTimeout=10 -i $env:USERPROFILE/.ssh/id_ed25519_kindle -p 2222 root@<kindle-ip> 'cat /sys/class/graphics/fb0/bits_per_pixel /sys/class/graphics/fb0/virtual_size /sys/class/graphics/fb0/stride'
ssh -o BatchMode=yes -o ConnectTimeout=10 -i $env:USERPROFILE/.ssh/id_ed25519_kindle -p 2222 root@<kindle-ip> 'cat /dev/fb0' > kppmods/.cache/kindle-plus/live-framebuffer.raw
```

Use binary-preserving native redirection (PowerShell 7.4+), or capture binary
stdout with Python. Do not decode raw bytes as text. This device reported 8 bits
per pixel, virtual size 1872x4960 and stride 1872. The first buffer contained the
current image, visible region 1860x2480. These are observed framebuffer values,
not general assumptions for every device or display mode.

Local decoding with Pillow:

```python
from pathlib import Path
from PIL import Image

p = Path("/mnt/c/Users/<you>/Desktop/kindle-modding/kppmods/.cache/kindle-plus")
image = Image.frombytes("L", (1872, 4960), (p / "live-framebuffer.raw").read_bytes())
image.crop((0, 0, 1860, 2480)).save(p / "home-verified.png")
```

Pillow was installed in WSL, but absent from the workspace Windows `.venv`.
Inspect the decoded image. In this run the ad was gone and Recommended For You
followed Recent items directly. The user then confirmed “It worked.”

## Backups and rollback

Final pre-deploy PC backup: `backups/kindle-backup-20261111-232921.tgz`.
Device payload backup: `/mnt/us/.eink-sdk-backup-20261111-232921`.
Do not commit either backup. The PC archive contains payload and state paths;
the device backup contains the payload files replaced by deployment.

Disabling `hide-kindle-plus` and applying/reloading restores stock rendering.
Restoring older payloads requires the saved backup plus runtime link/activation
handling; there is no automatic opkg rollback. Obtain permission before either
operation. A reload or backup alone is also a device write.

## Repository references

The workspace and `kppmods/` have independent Git histories. Extension/core
implementation: `kppmods` commit `7ca48c0` — “Hide Kindle+ Home promotions including
template 13 announcements”, on branch `kindle-modding/retitle-workplace`.
The workspace commit containing this note also records the deployment helper
and AGENTS.md knowledge-maintenance instructions.
