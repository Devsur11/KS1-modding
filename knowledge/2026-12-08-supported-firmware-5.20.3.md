# 2026-12-08: Supported firmware is 5.20.3 only

## Decision

Firmware **5.20.3** is the only supported version for this workspace. The
earlier 5.20.0.1/5.20.x references in docs and instructions were outdated and
have been corrected.

## Changes

- `README.md`: the device description now says firmware 5.20.3.
- `AGENTS.md`: target device is 5.20.3 (only supported version); app builds use
  `npm run build -- 5.20.3`.
- `docs/01-prerequisites.md`: firmware row is 5.20.3 (only supported version).
- `docs/02-host-setup.md`: standalone app build examples use 5.20.3.
- `docs/06-deploy.md`, `docs/07-extensions.md`, `docs/09-troubleshooting.md`:
  firmware-match wording changed from 5.20.x to 5.20.3.

Historical `knowledge/` notes still mention 5.20.0.1 and 5.20.1 as evidence from
earlier investigations. They are not support statements; the current support
policy is 5.20.3 only.

## Validation

```sh
grep -RIn '5\.20\.0\.1\|5\.20\.x' README.md AGENTS.md docs/
```

The only remaining hit is the historical note about the removed 5.20.1
emulator instance in `AGENTS.md`, which records past state rather than support.

## Limitations

- The native extensions and Browser patch target the 5.20.3 symbols/build. A
  different firmware is unsupported even if the UI happens to load.
- The emulator uses the same 5.20.3 image and the same `kindlehf` payload.
