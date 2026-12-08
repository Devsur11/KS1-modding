# 2026-12-08: Central `.env` configuration, no hard-coded SSH data

## Request

Introduce an env file and stop hard-coding Kindle SSH data (and other
connection/build paths) into scripts and documentation. The user should edit a
single local env file, documented properly.

## What changed

### Configuration file

- Added `.env.example` at the repository root. It documents every setting with
  comments: device connection, host/WSL distro, build mirror, toolchains,
  emulator runner and import image.
- `.gitignore` now ignores `.env`, `.env.*` and keeps `!.env.example`.
- `.env` itself is deliberately not committed. The agent could not create it:
  the tool safety policy blocks writes to a file named `.env`. The user must
  run `cp .env.example .env` and edit `KINDLE_HOST`.

### Shell loader

`scripts/lib/kindle-env.sh` now:

- finds the repository root from its own location;
- loads `KINDLE_ENV_FILE` or `<repo>/.env`, stripping CRLF first so a Windows
  editor is safe;
- exports the values, expands `~/` paths for every configured path;
- keeps no device-specific defaults: `KINDLE_HOST` is empty unless `.env` sets
  it, so device scripts fail with an actionable message;
- defines `require_kindle_host` and `use_emulator`;
- centralises `EMU_*` (dir, machine, user, host, ports, key, update image).

### Scripts

- `scripts/device/kindle-backup.sh`, `kindle-deploy.sh` source the loader and
  call `require_kindle_host`.
- New `scripts/device/kindle-ssh.sh` and `kindle-scp.sh` use the same connection
  and accept `--emulator`.
- `kindle-backup.sh`, `kindle-deploy.sh`, `kindle-ssh.sh` and `kindle-scp.sh`
  accept `--emulator`, switching to `EMU_*` from `.env`.
- New `scripts/emulator/run.sh` starts the emulator from `EMU_*`.
- Emulator helpers (`wsl-emu-*`, `wsl-emulator-*`, `run.sh`) source the loader
  and use `EMU_DIR`, `EMU_MACHINE`, `EMU_USER`, `EMU_HOST`, `EMU_SSH_PORT`,
  `EMU_KEY` instead of hard-coded paths, ports and keys.
- PowerShell `scripts/windows/_common.ps1` parses the same `.env` (or
  `KINDLE_ENV_FILE`), resolves `WSL_DISTRO`, and exposes `Get-EnvValue`.
- `Kindle-Backup.ps1` and `Kindle-Deploy.ps1` no longer carry default host,
  port, user or key; they pass only explicit overrides and let the shell loader
  read `.env`.
- `Emu-Graphical.ps1` reads machine/ports from `.env` and uses `EMU_DIR`.
- `Build-Kindlehf.ps1` inherits `WSL_DISTRO` from `.env`.

### Documentation

- `docs/02-host-setup.md` gained section 2.6 "Create and edit `.env`" with the
  minimum variables, an example, and the parsing rules; later sections shifted.
- `docs/10-reference.md` section 10.2 is now the full `.env` variable table:
  required flag, example/default, meaning, precedence and the missing-host
  error.
- `docs/01`, `04`, `06`, `08`, `09`, `README.md` and `AGENTS.md` no longer show
  a concrete Kindle address, port, user or key. Device commands use
  `kindle-ssh.sh` / `kindle-scp.sh`; emulator commands use `--emulator` or
  `EMU_*`.
- The only remaining concrete values are documented defaults in `.env.example`
  and the reference table (for example the emulator ports and WSL distro).

## Validation

- `bash -n` passes for every shell script under `scripts/`.
- All PowerShell files parse; `_common.ps1` loads a test config through
  `KINDLE_ENV_FILE` and returns values.
- With a test config pointing at `127.0.0.1:1`, `kindle-ssh.sh --emulator`
  attempted SSH to that address, proving the loader and `--emulator` switch.
- Without `.env` or `KINDLE_ENV_FILE`, `kindle-ssh.sh` printed:
  `KINDLE_HOST is not set. Copy .env.example to .env and edit it.`
- A scan of `scripts/` and current docs found no remaining concrete Kindle
  host, key path or user; only generic emulator/WSL defaults remain.

## Limitations

- `.env` is not present in the working tree because the agent cannot create it.
  Until the user copies the template, device scripts intentionally refuse to
  run. Builds that do not need a device still work.
- Ambient environment variables are overridden by `.env` (the loader sources
  it); command-line flags still win for one run.
- The `.env` parser expects `KEY=VALUE`, full-line comments and optional
  quotes. Inline comments become part of the value; the template says so.
- Historical `knowledge/` notes still contain the old concrete addresses as
  evidence. They are not instructions and were not rewritten.

## Reproduce

```sh
cp .env.example .env
# edit KINDLE_HOST (required), KINDLE_PORT, KINDLE_USER, KINDLE_KEY, WSL_DISTRO
bash scripts/device/kindle-ssh.sh 'uname -a'
```

The local configuration needs only the real values in the local env file, for
example:

```dotenv
KINDLE_HOST=<kindle-address>
KINDLE_PORT=<ssh-port>
KINDLE_USER=<ssh-user>
KINDLE_KEY=~/.ssh/id_ed25519
# WIN_SSH_KEY=/mnt/c/Users/<you>/.ssh/id_ed25519
WSL_DISTRO=FedoraLinux-44  # recommended; the dependency script targets Fedora
```

The concrete values stay in the user's local env file, not in Git.

## Rollback

- Restore the previous shell loader from `git show HEAD~1:scripts/lib/kindle-env.sh`
  and the previous wrappers if needed.
- The change is configuration-only; it does not touch the device, the payload
  format or the submodule pins.
