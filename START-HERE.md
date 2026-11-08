# Kindle UI Modding — kppmods setup

All setup lives in this folder: `Desktop\kindle-modding\`
Nothing else on the Desktop was touched.

## What is inside

- `kppmods\` — clone of https://github.com/katadelos/kppmods
  - `vendor/react-kindle` submodule initialized (required for UI work)
  - `node_modules\` installed via `npm ci` (259 packages)
- `.venv\` — Python 3.12 venv with `kppmods/requirements-dev.txt`:
  pre-commit 4.6.2, ruff 0.17.0, clang-format 23.1.3

Verified on 2026-11-08 (Windows):
- `node v26.13.0` (satisfies `^22.18.0 || >=24.11.0`), npm, git OK
- `npm run lint` → pass
- `node preview/server.mjs` → `KPPMods workbench: http://127.0.0.1:4173`, HTTP 200

## Mod the Kindle UI (browser, no Kindle needed)

```powershell
cd C:\Users\<you>\Desktop\kindle-modding\kppmods
npm run dev
```

Open http://127.0.0.1:4173 — bundled extensions + component gallery.

Useful variants:
```powershell
npm run dev -- --package launcher --package quick-settings --profile kt6
npm run dev -- --package reading-tools
npm run dev -- --port 4174
```

Make your first extension (from `docs/extensions.md`):
```powershell
mkdir extensions\reading-tools
# create extensions\reading-tools\manifest.json and main.jsx (see docs/extensions.md)
npm run dev -- --package reading-tools
```

Reference docs in `kppmods\`:
- `docs/extensions.md` — write a UI extension
- `docs/extension-api.md` — React hooks, contributions, device commands
- `docs/manifest.md` — manifest format
- `preview/README.md` — workbench options/limits
- `extensions/custom-icons`, `extensions/quick-settings`, `extensions/statusbar` — examples

Python lint tools:
```powershell
..\.venv\Scripts\python.exe -m ruff --version
..\.venv\Scripts\pre-commit.exe --version
```

## Device / native builds (WSL Fedora — READY for kindlehf)

Native ARM builds run in WSL `FedoraLinux-44` (home `~/kppmods`, Linux clone).
Installed there: cmake 4.3, patch, python 3.14, node v24.18, rsvg-convert,
koxtoolchain deps, plus ARM hardfloat toolchain (COPR) with compat roots:
- `~/kindle-toolchain/arm-kindlehf-linux-gnueabihf` (working now)
- `~/kindle-toolchain/arm-kindlepw2-linux-gnueabi` (compat symlink; exact TC via koxtoolchain)

Verified: full `kindlehf` build (UI ON) → `dist/kindlehf` with ARM
`usr/bin/kppmod`, host libs, native modules, all 12 extension payloads.

```powershell
.\Build-Kindlehf.ps1                       # kindlehf, full UI
.\Build-Kindlehf.ps1 -Target kindlepw2 -CoreOnly
wsl -d FedoraLinux-44 --exec bash /mnt/c/Users/<you>/Desktop/kindle-modding/build-kindlehf.sh --sync-from-windows
```

Dist output (WSL): `~/kppmods/dist/kindlehf`, visible on Windows at
`\\wsl$\FedoraLinux-44\home\<you>\kppmods\dist\kindlehf`.
For period-correct firmware glibc (5.16/5.18), build exact toolchains
(30-90+ min): `wsl ... ./build-koxtoolchain.sh --target both`.
`build-kindlehf.sh` auto-prefers `~/x-tools` when present.
IPK packaging still needs the private eink-sdk (not included).

## Kindle SSH: backup + deploy

Needs jailbroken Kindle with root SSH + eink-sdk/opkg already installed.
Default: `root@<old-kindle-ip>:22` (USBnet). Override with
`--host/--port/--user/--key` or `KINDLE_HOST/PORT/USER/KEY` env.

```powershell
.\Kindle-Backup.ps1                                    # -> backups\kindle-backup-<ts>.tgz
.\Kindle-Backup.ps1 -KindleHost 192.168.1.50 -Port 22
.\Kindle-Deploy.ps1                                    # auto-backs up, then installs kindlehf payload
.\Kindle-Deploy.ps1 -Target kindlepw2 -SkipBackup
```

Deploy copies `dist/<target>/usr/{bin/kppmod,lib/kppmods,share/kppmods}`
into `/mnt/us/.eink-sdk/usr/...`, keeps a device-side backup at
`/mnt/us/.eink-sdk-backup-<ts>`, then runs `kppmods-start` and `kppmod status`.
Restore = unpack the newest `backups\kindle-backup-*.tgz` paths back to the
same device locations, then `kppmods-start`.
See `kppmods/docs/building.md`, `docs/runtime.md`, `docs/development.md`.
