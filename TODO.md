# TODO

## P1 — make the custom legacy extensions work on this 5.20.3 device

- [ ] `home-quick-notes`: native gate discovery fails closed on 5.20.3
      (`Notebook feature defaults missing or ambiguous; no patch applied`,
      initialization failed 95). Update the `NotebookTabRearchitecture`,
      `UCM-QN` and `AddToWorkspace` discovery for the 5.20.3 binary.
- [ ] `browser-downloads`: browser patch does not work on 5.20.3. Check the
      Chromium build hash guard and the framework profile/preload path.
- [ ] Audit the remaining custom extensions on 5.20.3
      (`hide-recently-added-close`, `workplace-tab`, status/quick tools) for
      missing gates, changed paths or native errors.

## P2 — expose the new-navigation swipe-up enablement

- [ ] `new-navigation-ram` currently requires running
      `scripts/apply-swipe-up.sh` (or the `apply-swipe-up` action) once after a
      full boot. Expose this in the Mods UI and/or self-enable after the first
      user interaction, while still waiting for KPP task-switcher readiness.

## P3 — real-device persistence

- [ ] Verify the swipe-up action after a real reboot (user currently requires
      no reboot). Document the one-time post-boot step.
- [ ] Re-run the `/var/local` before/after comparison after the legacy
      extension fixes; keep `/var/local` flag writes at zero.
