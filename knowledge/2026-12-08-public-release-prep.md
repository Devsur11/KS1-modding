# 2026-12-08: Public-release preparation

## What changed

- Added an MIT `LICENSE` for the repository's original code and
  `THIRD_PARTY_NOTICES.md` for the submodules and packed tarball.
- Added a device-brick / data-loss disclaimer to the README.
- Enabled `launcher` (App Launcher) in the fresh-install set so `system-tools`
  (Kindle Tools) has an entry point. The remaining defaults are unchanged.
- Updated the KPM wording: the jailbreak installs `/var/local/kmc/bin/kpm` and
  `sqlite3`; it is not a separate first-install step. If the entry is missing,
  the jailbreak is incomplete.
- Rewrote Git history to remove local IP addresses, usernames, the personal
  notebook folder name, and the deleted screenshot/asset images from every
  reachable commit on `main`.

## Release caveats

- The GitHub repository must be made public by its owner.
- Upstream submodules did not publish license metadata that GitHub could
  detect; `THIRD_PARTY_NOTICES.md` records this.
- The clean-machine install path still needs an end-to-end run before a public
  "works everywhere" claim.
