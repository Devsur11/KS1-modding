# 2026-12-08: Documentation restructure from reader feedback

## Request

Rework the docs around a review that found blockers and confusing ordering:
prerequisite checks before the repo exists, dependency install before clone,
backup at the end of the SDK page, `kppmods-start` before deploy, missing
rollback/return-to-stock commands, optional steps not marked, and no quick start.

## Changes

### 01 / 02

- Removed the `kindle-ssh.sh` check from 01; it needed the repo and `.env`.
  The connection check is now 2.7, after clone and configuration.
- Reordered 02: WSL install → clone inside WSL (`sudo dnf install -y git`
  first) → dependency install → optional Node 16/Python lint → `.env` → device
  check → native Linux. Git is explicitly run inside WSL because a Windows
  checkout can break shell scripts with CRLF.
- The submodule note now says a leading `-` on the optional emulator is normal.
- The device check says it only reads `uname` and changes nothing.
- KOReader users are told to set `KINDLE_PORT=2222`.
- Added a success line to each setup step.

### 03 / 04 / 05

- Marked koxtoolchain and the Fedora COPR compat toolchain as optional; Bootlin
  is the first-install path.
- Moved backup to 4.1, before the SDK is installed.
- Removed the activation/`kppmods-start` section from 04; activation is now
  only in 06.6, after deploy, because `kppmods-start` may not exist before then.
- Split 4.6 into **offline bundle** and **local network feed**, and marked both
  optional.
- 05 now has a distinct **first build** (`--clean`, WSL and PowerShell) and a
  **rebuild** command.
- Moved extension development and the browser workbench to
  `docs/11-development.md`.

### 06

- Firmware 5.20.3 requirement is now at the top, before any deploy step.
- 6.1 states the SDK backup does not cover notebooks, `ksdk.content.db*`,
  `ksdk.asset.db*` or the Carafe flags, and gives commands to copy them before
  Scribe Toolkit.
- 6.3 shows the plain deploy first; variants are optional and `kindlepw2` is
  marked as other-Kindle-only.
- 6.5 now says to open **Settings → Mods → Scribe Toolkit** and describes the
  expected toggles; the vague knowledge reference is a real link.
- 6.7 has copy-paste restore commands for the device-side backup and the PC
  tarball.
- 6.8 adds the return-to-stock path: disable extensions, remove the three
  `/var/local` flags (or `navigation.sh clear`), reboot, and optionally remove
  the SDK.
- Removed the `workplace-tab` history from user docs.

### README

Added a quick start: clone, `.env`, toolchain, SDK, backup, build, deploy,
enable Scribe Toolkit, with a Windows build/deploy variant.

### Scripts

- `kindle-scp.sh` gained `--download` and recursive copy, used by the backup
  steps.
- `kindle-backup.sh` now archives `manifests/` so a PC backup can restore links.
- `kindle-deploy.sh` backs up `manifests/kppmods.links` with the payload.

## Validation

- `bash -n` passes for every shell script.
- All PowerShell files parse.
- `git diff --check` is clean.
- Relative Markdown links resolve.
- Key anchors checked against the renumbered headings.

## Limitations

- The backup/catalog copy is a raw file copy while the framework may be
  running; treat it as a rollback snapshot, not a live SQLite backup.
- The docs were validated by inspection and offline checks, not by a fresh
  install on a clean device.
