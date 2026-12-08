# 2026-12-08: Fresh-install enabled extension set

## Request

Configure which extensions are enabled after a fresh deploy, without exposing a
user-facing setting. The selection was made by the maintainer.

## Selected defaults

Always enabled (required by the runtime):

- `ui-host`
- `mod-manager`

Enabled after a fresh install:

- `scribe-toolkit`
- `kindle-package-manager`
- `system-tools`
- `browser-downloads`

Disabled after a fresh install:

- `launcher`
- `custom-icons`
- `quick-settings`
- `quick-tools`
- `status-items`
- `org.kppmods.statusbar`
- `antidox`
- `hide-help`
- `hide-legal`
- `fake-registration`

## Implementation

- `scripts/device/kindle-deploy.sh` carries the deny-list as
  `DEFAULT_DISABLED_JSON`. It is not read from `.env` and there is no CLI flag.
- On deploy, if `/mnt/us/.eink-sdk/var/lib/kppmods/disabled.json` does **not**
  exist, the script writes that JSON. `kppmods-start` then imports it through
  `kppmod --prepare-runtime`.
- Existing installs keep their saved `disabled.json`; a redeploy does not
  overwrite user choices. Removing the file makes the next deploy apply the
  default set again.
- `ui-host` and `mod-manager` are force-enabled by the runtime regardless of the
  file.

Initial experiments added `KPP_DISABLED_EXTENSIONS` to `.env` and a
`--reset-disabled` flag. Both were removed: the maintainer wants the default
fixed in the repository, not exposed to users.

## Docs

- `docs/06-deploy.md` states the fresh-install enabled set and that later
  deploys keep the saved set.
- `docs/07-extensions.md` states the default set and how to change it after the
  first start (`Settings → Extensions` or `kppmod apply`).
- `docs/10-reference.md` and `AGENTS.md` no longer mention the env variable or
  reset flag.

## Caveats

- `system-tools` (Kindle Tools) contributes only launcher apps. With
  `launcher` disabled in this selection, its Library/Settings entries have no
  App Launcher to appear in. Enable App Launcher if those entries are wanted.
- `kindle-package-manager` is enabled in the set but remains unavailable until
  `/var/local/kmc/bin/kpm` and `sqlite3` exist; the runtime marks it
  unavailable rather than crashing.
- `browser-downloads` needs the stock Chromium build; it is present on the
  Scribe.

## Validation

- `bash -n` passes for `kindle-deploy.sh`.
- PowerShell files parse.
- `git diff --check` is clean.
- No `.env` or CLI knob for the selection remains.

## Rollback

Change `DEFAULT_DISABLED_JSON` in `kindle-deploy.sh` and redeploy a fresh
install, or change an existing device with
`kppmod apply '["id", ...]'`. Remove
`/mnt/us/.eink-sdk/var/lib/kppmods/disabled.json` to make the next deploy write
the new default.
