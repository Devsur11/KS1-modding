# 2026-12-07: Repository reorganisation, submodules and complete docs

## Request

Make `Desktop\kindle-modding` a self-contained repository that anyone can
follow: upstream projects as submodules, instructions that do not skip steps,
and a layout that is not a flat pile of scripts. The only intentionally skipped
subject is device provisioning (jailbreak + root SSH), which gets one statement
of requirement.

## What changed

### Submodules

The four nested checkouts are now recorded submodules; `.gitmodules` and the
index gitlinks are committed by the parent repository.

| Path | URL | Recorded commit at reorg |
| --- | --- | --- |
| `kppmods/` | `https://github.com/Devsur11/kppmods` | `897130d` (branch `feature/carafe-quick-settings`) |
| `eink-opkg-beta/` | `https://github.com/katadelos/eink-opkg-beta` | `dc1521b` (`main`) |
| `react-kindle/` | `https://github.com/katadelos/react-kindle` | `158ba72` (`main`) |
| `eink-emulator/` | `https://github.com/katadelos/eink-emulator` | `d14ba32` (`main`, optional) |

`kppmods/`, `react-kindle/` and `eink-emulator/` were previously ignored;
`eink-opkg-beta/` was untracked. The `.gitignore` now only covers local state
(`.venv/`, `node_modules/`, `.cache/`, `out/`, `backups/`, `New-navigation/`).

### Layout

```text
docs/           10 ordered pages (prerequisites → reference)
scripts/windows PowerShell entry points with repo-relative paths
scripts/build   host setup, toolchain, cross-build
scripts/device  backup, deploy, cleanup
scripts/emulator optional QEMU loop
scripts/lib     shared kindle-env.sh
scripts/tools   screenshot conversion, kindletool wrapper
vendor/         packed react-kindle tarball
tests/          offline fixture
knowledge/      this log
```

`START-HERE.md` was replaced by `README.md` plus `docs/`. Its outdated default
host (`<old-kindle-ip>`) was not carried over; the documented default is
`<kindle-ip>:2222`, matching `AGENTS.md` and `kindle-env.sh`.

### Script changes

- Windows wrappers derive the repo root from `$PSScriptRoot` and convert it to
  a WSL path (`scripts/windows/_common.ps1`); the old hard-coded
  `C:\Users\<you>\...` paths are gone.
- `scripts/lib/kindle-env.sh` derives `WIN_ROOT` from its own location and
  makes `WIN_SSH_KEY`, toolchains, mirror and backup paths overridable.
- `build-kindlehf.sh` sources `../lib/kindle-env.sh`, uses `$KPPMODS_URL`, and
  checks for a toolchain with a glob-safe test.
- `kindle-backup.sh` / `kindle-deploy.sh` source `../lib/kindle-env.sh`;
  `kindle-deploy.sh` still calls `kindle-backup.sh` in the same directory.
- `wsl-rebuild-bootlin.sh` calls the moved build script and uses `$LINUX_SRC`.
- Emulator helpers now default to the surviving `scribe1-5203dl` instance and
  port 4042 (previously `scribe1-5201` / 4022, both removed).
- `wsl-emu-verify.sh` writes `/tmp/emu-kppmods.png` and uses the moved
  `convert-shot.py`.
- `wsl-emulator-tools.sh` installs `kindletool.real` plus the stdin-safe
  wrapper instead of installing the raw binary.
- `wsl-emulator-qemu-tip.sh` imports firmware only when `EMU_UPDATE_BIN` is
  set; the removed 5.20.1 path is gone.
- `tests/test-clear-kpp-crash-data.py` points at
  `scripts/device/clear-kpp-crash-data.sh`.

### Documentation

`README.md` and `docs/01..10` cover: prerequisites, host setup, toolchain,
device SDK/opkg, build, deploy, extension catalog and prerequisites, emulator,
troubleshooting and reference. The build page records that only
`release.json` extensions are built (16), that `epub/` has a separate package
flow, and that `navigation-labels/` is empty. The deploy page records the
manifest requirement and the rollback paths.

## Evidence and decisions

- `git -C kppmods status` showed branch `feature/carafe-quick-settings` at
  `897130d`, 58 commits ahead of `origin/main`, clean tree. `git branch -r
  --contains HEAD` returned nothing: the commit is not on any remote.
- A submodule pointing at `katadelos/kppmods` would therefore record an
  unfetchable tree ("reference is not a tree" on clone). The user chose a fork
  as the submodule source.
- `https://github.com/Devsur11/kppmods` did **not** exist at reorg time
  (`git ls-remote` → "Repository not found"), and no `gh` CLI is installed.
  The fork was created and the branch pushed afterwards; see the follow-up
  section.
- `eink-opkg-beta` contains the device installer only: `install.sh`,
  `bootstrap/{kindlehf,kindlepw2,kindle5}.tar.gz`, and feeds. It has no
  `support/scripts/build-opkg` or host `patchelf`, so it is not the private IPK
  build SDK.
- `kppmods/cmake/extensions.cmake` iterates `release.json`; `epub/` is absent
  from that list and `navigation-labels/` is an empty directory.
- The Windows `kppmods/dist/kindlehf` copy was stale (2026-11-20) and still
  contained `workplace-tab`; the WSL mirror at `~/kppmods/dist/kindlehf`
  (2026-12-07 18:59) had the current 16-extension set. The docs warn against
  deploying the stale copy.

## Reproduce

```sh
# submodule registration (already done in the reorg commit)
git submodule add https://github.com/katadelos/eink-opkg-beta eink-opkg-beta
git submodule add https://github.com/katadelos/react-kindle react-kindle
git submodule add https://github.com/katadelos/eink-emulator eink-emulator
git submodule add https://github.com/Devsur11/kppmods kppmods

# publish the kppmods fork (manual; repo must exist on GitHub first)
git -C kppmods remote add fork https://github.com/Devsur11/kppmods
git -C kppmods push -u fork feature/carafe-quick-settings
```

## Validation

- `git submodule status` lists four pins; the nested HEADs match the table.
- `bash -n` passes for every shell script (run after the reorg).
- `python3 tests/test-clear-kpp-crash-data.py` passes with the moved path.
- The PowerShell wrappers parse and resolve the repo root; no hard-coded
  user-specific paths remain outside the historical notes.
- Documentation links were checked against the final file names.

## Limitations

- The guide was validated by inspection and offline tests, not by a full clean
  machine + fresh Kindle run.
- The parent repository now lives at `https://github.com/Devsur11/KS1-modding`
  and the `kppmods` fork branch at `897130d` is published; reorg-time absence of
  that fork is historical evidence, not a current blocker.

## Follow-up (same day)

The two publishing steps were completed after the reorg commit:

```sh
git -C kppmods remote add fork https://github.com/Devsur11/kppmods
git -C kppmods push -u fork feature/carafe-quick-settings
# fork ref: 897130d2276ca441d1ae8df90bd51de1654fef70

git remote add origin https://github.com/Devsur11/KS1-modding.git
git push -u origin main
```

Verification:

```sh
git ls-remote https://github.com/Devsur11/kppmods \
  refs/heads/feature/carafe-quick-settings
git ls-remote https://github.com/Devsur11/KS1-modding refs/heads/main
```

### Consolidation to one branch (same day)

`feature/carafe-quick-settings` was a strict superset of `main`: `origin/main`
was an ancestor (`git rev-list --left-right --count origin/main...HEAD` → `0 58`),
so no merge commit or conflict resolution was needed.

Executed:

```sh
git -C kppmods switch main
git -C kppmods merge --ff-only feature/carafe-quick-settings   # fbe4cb4..897130d
git -C kppmods push fork main
git -C kppmods branch -u fork/main main
git -C kppmods branch -d feature/carafe-quick-settings
git -C kppmods branch -d kindle-modding/retitle-workplace
```

`kindle-modding/retitle-workplace` (8c7bc5c) had no unique commits; it was an
ancestor of the feature branch.

Current state: local `kppmods` has only `main` at `897130d`, tracking
`fork/main`. The fork also has only `main` at the same commit (the remote
feature ref was deleted after the user ran the blocked command), so the parent
pin remains valid and a fresh clone checks out the full extension set.

The remote feature branch deletion used:

```sh
git -C kppmods push fork --delete feature/carafe-quick-settings
```

The commit remains reachable from `main`, so deleting the ref lost nothing.

## Rollback

- Parent repository: `git revert` the reorg commit (the file moves are tracked
  renames) or check out the commit before the reorg (`git log --grep='Point the
notebook note'`).
- Submodule registration: remove the `.gitmodules` entry and the gitlink, then
  un-ignore the path.
- Device: unchanged by this work; `backups/` and the device-side
  `.eink-sdk-backup-*` copies remain the rollback for deployments.
