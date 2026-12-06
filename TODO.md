# TODO

## P1 — make the custom legacy extensions work on this 5.20.3 device

- [x] Home title: the 5.20.3 V2 chrome parser reads `navBarConfig.title`;
      the Home payload omitted it. The UI host now merges `title: "Home"` into
      every KPP_HOME `configureChrome` call and the re-sent profile (commits
      `da1b198`, `d493f01`, `edf96df`). The native preload also keeps the
      Carafe flag view in RAM; the release build must export its file
      interposers (`-fvisibility=hidden` otherwise hides them). A partial
      profile always triggers a full resend; the host unit test prints
      `HOST_TITLE_TEST_OK`.
- [x] `home-quick-notes`: added 5.20.3 gate layouts (UCM-QN branch +2, feature
      52; AddToWorkspace load/branch/feature +2). Module now reports success
      with `errors: 0`.
- [x] `browser-downloads`: updated the 5.20.3 Chromium build ID, rejection
      offset `0x3e6b8`, and SHA-256 guard. Browser launches with the native
      shim mapped.
- [ ] Audit the remaining custom extensions on 5.20.3
      (`hide-recently-added-close`, `workplace-tab`, status/quick tools) for
      missing gates, changed paths or native errors.
- [x] Status-bar entries installed on 5.20.3: KPM opens
      `KPP_MOD_KINDLE_PACKAGE_MANAGER_MANAGER`; SSH opens a one-shot route that
      toggles the server and returns Home. Native statusbar reports both
      `kindle-package-manager:kpm` and `quick-tools:ssh` icons installed with
      zero errors (commit `558caca`).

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
