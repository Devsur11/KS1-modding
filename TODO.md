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

- [x] `new-navigation-ram` now auto-applies the quickstepd UX-refresh shim
      from its UI hook (commit `6f3e0f6`). It waits for KPP age ≥45 s and
      `TaskSwitcherDataProvider`, is idempotent when the shim is already
      mapped, and uses a `/var/run` lock so reloads cannot restart quickstepd
      repeatedly. The UI hook retries up to four times, 30 seconds apart, and
      the script verifies the shim after the restart. The manual
      `apply-swipe-up` action remains as a fallback.
- [x] Final design settled: the three real `T1` flags are required because
      KPP's local weblab manager checks file existence before the treatment
      hook; RAM-only is not viable for that check. `new-navigation` keeps a
      `/mnt/us` backup with `.meta` sidecars (vfat cannot store owner/mode) and
      a standalone `clear` recovery script. Run `clear` then `enable` once to
      record the true stock state (all absent).

## P3 — real-device persistence

- [ ] Verify the swipe-up action after a real reboot (user currently requires
      no reboot). Document the one-time post-boot step: activate the runtime,
      start kppmods, and let `new-navigation-ram` restart quickstepd.
- [x] Verify the disable path on the real device (2026-12-07): disable removes
      the three flags and the backup markers; after a KPP reload the classic
      stock UI returns (bottom Home/Library/Workspace/More bar, no Carafe
      rail). Re-enabling restores the Carafe rail and the `Home` title.
- [ ] Verify `sh /mnt/us/kppmods-navigation-flags.sh clear` with kppmods
      stopped, i.e. the standalone recovery path on a stock boot.
- [x] Redeploy the narrowed RAM patch (library-rearch gates only; stop forcing
      the Carafe getters/feature IDs) and the `.meta` gid fix (build
      `20261207-003123`). Backup now records `9000 150 664`; `kppmod status`
      reports `errors: 0`.
- [ ] Re-run the `/var/local` before/after comparison after the legacy
      extension fixes. The only intentional writes are the three Carafe flags;
      any other change is a regression.
