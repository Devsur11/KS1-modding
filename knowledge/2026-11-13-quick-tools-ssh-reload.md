# Quick tools: SSH toggle and Reload UI in Quick Settings — 2026-11-13

## Result and scope

New extension `quick-tools` 1.0.0 adds two buttons to the Quick Settings sheet
(the swipe-down menu): **SSH** (key-only dropbear server toggled from the
panel, authenticated with KOReader's public keys) and **Reload UI** (restarts
the interface through the runtime's own reload path). Both icons are new SVGs.

Deployed to the **real Kindle** (Scribe 1, firmware 5.20.1.0.2) on 2026-11-13
06:18 and re-deployed at 06:22 with the port/host-key fallbacks:

- backup `backups/kindle-backup-20261113-062245.tgz` (+ device-side
  `/mnt/us/.eink-sdk-backup-20261113-062244`);
- `kppmod status` after the deploy: KPP alive, `errors 0`,
  `pending_jobs []`, `quick-tools` evaluated;
- read-only framebuffer capture (`kppmods/.cache/real-fb2.png`) shows the sheet
  with **SSH** and **Reload UI** in the last row;
- the runtime action `ssh-toggle` started the server on **2223** (KOReader's own
  dropbear owns 2222), `ssh -p 2223 root@<kindle-ip>` with the KOReader key
  returned `uid=0(root)` / host `kindle`, and the next toggle closed 2223
  without touching KOReader's 2222.

Earlier emulator run (Scribe 1, firmware 5.20.1) verified:

- both buttons render in the sheet with their custom icons and the extension
  activates with zero native/UI errors (screenshot `kppmods/.cache/h1.png`);
- tapping **SSH** in the sheet started the server (`running 16859 2222`,
  `0.0.0.0:2222 LISTEN`) and tapping it again stopped it (port closed,
  `stopped`); the sheet closed after each tap as designed;
- the SSH server starts and stops with the same script the button uses, serves
  key-only logins from KOReader's key file, follows edits to that file, closes
  the port and firewall rules on stop, and rejects wrong keys and password auth;
- the manifest actions run through the runtime, and `ssh-toggle` opened the
  port, accepted a login with the KOReader key (`uid=0(root)`) and closed it
  again on the next toggle;
- the `reload-ui` action restarted KPP (pid 11267 -> 13629, all 17 extension
  scripts re-evaluated).

Two gaps in the visual verification:

1. **Tap position.** In this emulator the grid cell's touch box sits lower than
   its icon: taps at the icon centre (y≈600) did nothing, while (933,700) just
   below the label worked. Both new buttons and the stock ones behave the same
   way, so this is the emulator's coordinate mapping, not the extension.
2. **On-state icon.** The panel showed the "off" icon while the server was
   running because the state poll only ran while the sheet was mounted and the
   panel rendered before the first poll finished. `main.js` now also polls every
   4 s from activation, so the cached state (and therefore `iconOn`) is fresh
   when the sheet opens. That change is not visually confirmed: the emulator
   went into its flower screensaver and then failed to evaluate the UI scripts
   again after the last deploy. The toggle behaviour itself is confirmed.

## Why the KOReader key file is copied instead of used in place

KOReader's SSH plugin ships a patched dropbear whose `-R` option reads
`settings/SSH/authorized_keys` relative to the KOReader directory. We run a
dropbear with `-D <dir>` (a directory that holds an `authorized_keys` file).
It validates the whole directory chain before reading the file and refuses
group/world-writable paths. Measured on the emulator:

```
[13632] Failed listening on '2222': Address already in use      (separate test)
[13926] /tmp must be owned by user or root, and not writable by group or others
[14134] /var/local must be owned by user or root, and not writable by group or others
```

`/mnt/us` is `0777` and `/var/local` is `2775` on this firmware, so `-D
/mnt/us/koreader/settings/SSH` can never work. `/dev` is `tmpfs` mode `0755`
owned by root, so the extension mirrors the KOReader file into
`/dev/quick-tools-ssh/authorized_keys` (root, `0600`) at every start and on
every status poll and points dropbear at that directory. KOReader's file stays
the single source of truth; the copy exists only because of dropbear's
permission check. A symlink does not help: dropbear reads the target's content
but the resolved path still fails the writable-path check when the file lives
on `/mnt/us`.

### Which dropbear binary runs

Stock firmware does not ship one: on the real Kindle `/usr/sbin/dropbear` and
`/usr/bin/dropbear` do not exist, and the only server is KOReader's
`/mnt/us/koreader/dropbear` (v2026.92). The extension now tries
`/usr/sbin/dropbear`, `/usr/bin/dropbear`, `$koreader_root/dropbear` (derived
from the key path) and finally `PATH`. KOReader's build supports `-D`, so the
mirror works unchanged. Host key: our own `$state/host_ed25519` when
`dropbearkey` exists (emulator); otherwise KOReader's
`settings/SSH/dropbear_ed25519_host_key` (real device, where `dropbearkey` is
absent); otherwise `-R` with `cwd=$state`.

`dropbear -D` semantics were established empirically: the file must be
`<dir>/authorized_keys` (not `<dir>/.ssh/authorized_keys`); with the file in a
subdirectory dropbear starts fine and every login fails. The eink-SDK
`control/ssh-server` script uses the same layout.

## Verified server behavior (emulator)

```
sh <pkg>/scripts/ssh.sh status  -> "stopped", exit 1
sh <pkg>/scripts/ssh.sh start   -> "running 16721 2222", exit 0
netstat -ltn | grep 2222        -> 0.0.0.0:2222 LISTEN
```

Authentication through a QEMU hostfwd to guest 2222:

```
ssh -i <emulator key> -p 4026 root@127.0.0.1 id   -> uid=0(root)
ssh -i <throwaway key> -p 4026 root@127.0.0.1 id  -> Permission denied (publickey)
ssh -o PubkeyAuthentication=no ...                -> Permission denied (publickey)
```

Live key refresh: appending a second key to
`/mnt/us/koreader/settings/SSH/authorized_keys` and running `ssh.sh status`
made that key work; removing it revoked access. Negative and positive controls
both observed on the same running server.

Failure paths: a port already in use now makes the server move to the next free
port (up to +4) instead of failing; no key file anywhere exits 3 with an
actionable message; stop is idempotent and removes the iptables rules.

Real-device check (2026-11-13):

```
kppmod --request action ssh-toggle  -> port-file 2223, 0.0.0.0:2223 LISTEN
ssh -p 2223 root@<kindle-ip> id -> uid=0(root) / host=kindle
kppmod --request action ssh-toggle  -> 2223 closed, KOReader's 2222 untouched
```

## Reload UI

`kppmod reload` (the same command `kppmods-start` runs after every activation)
restarts the affected jobs, including `kppmainapp`. The extension starts it
detached one second after the tap so the broker's process-group cleanup cannot
kill the reload when KPP goes away. Observed: KPP PID 10247 -> 18505 and the
stock UI returned. A KPP-only reload (`kppmod reload <package>`) was tried
first and left the interface white because it restarts `kppmainapp` without the
rest of the stack; the full reload is what this button uses.

## Failed approaches and environment traps

1. **`kppmod reload <package-id>`** — restarts only `kppmainapp`. In this
   emulator that left KPP running without evaluating the JS host (white
   screen). The supported `kppmod reload` (all jobs) was adopted instead.
2. **Stale development session** — the emulator had `development.pollMs` in
   its config with no `state/development/host.js` (it had been deleted). Every
   reload then failed with "Development requires a UI runtime and uploaded
   host.js" and the UI stayed blank. `kppmod development-stop` cleared it. This
   was pre-existing emulator state, not caused by the extension.
3. **Guest reboot stalls before D-Bus.** After `system_reset` the emulator
   stopped at `system_setup` (its `platformmetricsd-send-notification` returns
   255), so dbus/framework/appmgrd never started and `kppmods-start` reported
   "KPP Mods service did not become ready". Recovery used in this session:
   patch the RAM copy of `/etc/upstart/system_setup.conf` so that notification
   is `|| true`, `initctl reload-configuration`, `initctl start system_setup`,
   then `devcap`, `dbus`, `lipcd`, `framework`, and finally `lab126_gui`.
   Emulator-only; nothing of this ships.
4. **KPP takes minutes to evaluate the UI under TCG.** `kppmod status` shows no
   "script evaluated" entries for ~4-5 minutes after a reload; the same run
   later reports all 17 scripts. Do not redeploy during that window.
5. **Touch input.** `input_manager` was stopped after the guest reboot; starting
   it restored taps. Taps on the appended row land lower than they look: the
   icon centre (y≈600) does nothing but y≈700 (below the label) works, for our
   buttons and for the stock `Apps` button alike. Modal dialogs ("Your Kindle is
   not registered", "Application Error") swallow taps until closed, and the
   emulator went into its screensaver during long waits, after which the UI
   scripts sometimes failed to evaluate at all.

## Files

- `kppmods/extensions/quick-tools/`: `manifest.json`, `main.js`, `assets/*.svg`,
  `scripts/ssh.sh`, `scripts/reload.sh`, `README.md`.
- `kppmods/release.json`: `quick-tools` added to the extension list.
- `kppmods/ui/adapters/quick-settings.js`: extension widgets are appended to the
  Quick Settings grid.

Runtime state on the device: `/dev/quick-tools-ssh` (mirror + pidfile, tmpfs),
`/var/local/kppmods/quick-tools` (host key, logs, optional fallback keys).

## Reproduce

```
python3 tools/packaging/package.py quick-tools build/staged/quick-tools
bash kindle-deploy.sh --host 127.0.0.1 --port 4022 --user root \
  --key ~/eink-emulator/build/ssh/id_ed25519 --target kindlehf
```

Enable in Settings -> Extensions (enabled by default), then reload.

The same operations can be driven from a shell through the runtime's native
action dispatch (the extension declares them in `manifest.json`):

```
. /mnt/us/.eink-sdk/control/env
echo '{"package":"quick-tools","action":"ssh-toggle"}' | kppmod --request action
echo '{"package":"quick-tools","action":"reload-ui"}'  | kppmod --request action
```

Observed evidence for the action path (emulator):

```
{"id":"9263-...-6","done":false,"pid":12518,"action":"ssh-toggle"}
[4s] listening=2 dropbears=3          # 0.0.0.0:2222 LISTEN
ssh -i <emulator key> -p 4026 root@127.0.0.1 id -> uid=0(root) / kindle
toggle again -> port 2222 closed
reload-ui -> kpp-before=11267, kpp-after=13629, evaluated=17
```

## Touch input in the emulator (resolved)

The Quick Settings sheet has a stock grid of six widgets (two rows); extension
widgets are appended after them (third row). Taps at the icon centre of our row
(y≈600) did nothing at first, which looked like the appended row being outside
the touchable frame. It is a coordinate issue: tapping the same cell slightly
lower (y≈700, just below the label) works, and the same offset applies to the
stock `Apps` button. With (933,700) the SSH button started the server and a
second tap (after reopening the sheet) stopped it.

Other emulator traps seen while testing this row:

- `input_manager` must be running (it was stopped after the guest reboot);
- modal dialogs ("Your Kindle is not registered", "Application Error") swallow
  taps until closed — they appear on their own on this unregistered instance;
- the device falls asleep into its flower screensaver during long waits, and
  after that KPP sometimes never evaluates its UI scripts (white screen); this
  needs another `kppmod reload` or a fresh boot.

The stock sheet computes `scrollViewHeight = windowHeight*167/ppi - sum(component
heights)` and applies it as `maxHeight`; the widget grid's sizing comes from
`initializeNumWidgets()` (a constant plus a few device flags). That is why the
hit boxes do not line up with the drawn icons in this emulator.

## Limitations

- Deployed and verified on the real Kindle (5.20.1.0.2) and the emulator (5.20.1).
  The sheet's touch was exercised only in the emulator; on the device the same
  actions were driven through `kppmod --request action` (identical script and
  arguments as the buttons) and the buttons were seen rendered in a read-only
  framebuffer capture.
- The on-state icon (`iconOn`) is wired to a 4 s status poll added after the last
  emulator check; the toggle itself is confirmed, the icon swap is not seen yet.
- Port 2222 is taken by KOReader's own dropbear on this device; the server
  auto-moves to the next free port (2223 observed). `sshPort` is the preference.
- An already authenticated session survives a stop until the client
  disconnects (same tradeoff as KOReader without "force close connections").
