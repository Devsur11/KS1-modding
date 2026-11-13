# Quick tools: SSH toggle and Reload UI in Quick Settings — 2026-11-13

## Result and scope

New extension `quick-tools` 1.0.0 adds two buttons to the Quick Settings sheet
(the swipe-down menu): **SSH** and **Reload UI**, both with circled glyphs in
the Kindle widget style (inverted/filled while active).

The SSH button controls **KOReader's own SSH server**: same binary
(`/mnt/us/koreader/dropbear`), same keys (`settings/SSH/authorized_keys`), same
host keys and the same pid file (`/tmp/dropbear_koreader.pid`), key-only (`-s`).
Starting or stopping from either the button or KOReader's menu is visible to the
other. Disabling the extension force-stops the server (sessions included); a
plain UI reload does not.

Deployed to the **real Kindle** (Scribe 1, firmware 5.20.1.0.2) on 2026-11-13
(06:18, 06:22, 06:35, 06:38; latest backup
`backups/kindle-backup-20261113-063851.tgz`):

- `kppmod status`: KPP alive, `errors 0`, `pending_jobs []`,
  `quick-tools` evaluated;
- `ssh.sh status` reports KOReader's live server: `running 21034 2222` (the pid
  file is KOReader's), and `start` returns the same line without touching it;
- `stop-if-disabled` is a no-op while `quick-tools` is not in `disabled.json`
  (server keeps running);
- read-only framebuffer capture (`kppmods/.cache/real-icons2.png`) shows the
  final icons: SSH as a **filled** circle with a white terminal (server on),
  Reload UI as an outlined circle with a circular arrow, matching the stock
  Lock Rotation / Sync / All Settings style.

Not exercised on the device: stopping the live KOReader server, because the
deploy connection itself runs through it (the same script's force-stop path was
verified on the emulator). Starting a second server on a free port was verified
in the previous iteration (2223 while KOReader kept 2222).

Earlier emulator run (Scribe 1, firmware 5.20.1) verified:

- both buttons render in the sheet with their custom icons and the extension
  activates with zero native/UI errors (screenshot `kppmods/.cache/h1.png`);
- tapping **SSH** in the sheet started the server (`running 16859 2222`,
  `0.0.0.0:2222 LISTEN`) and tapping it again stopped it (port closed,
  `stopped`); the sheet closed after each tap as designed;
- key-only logins from KOReader's key file, live key refresh, wrong-key and
  password rejection, firewall add/remove on start/stop;
- `stop-if-disabled` force-stopped a running server once `quick-tools` was put
  in `disabled.json`, and did nothing without that entry;
- the `reload-ui` action restarted KPP (pid 11267 -> 13629, all extension
  scripts re-evaluated).

One emulator quirk: the grid cell's touch box sits lower than its icon (taps at
the icon centre do nothing, just below the label works). Stock buttons behave
the same way, so it is the emulator's coordinate mapping.

## Managing KOReader's server

```
cd /mnt/us/koreader && ./dropbear -E -R -m -p <port> -P /tmp/dropbear_koreader.pid -s
```

- `-R` makes dropbear use/create `settings/SSH/dropbear_*_host_key`, so the
  device keeps KOReader's SSH identity; authorized_keys is the relative
  `settings/SSH/authorized_keys` that KOReader's patch reads.
- `-s` forces key-only, even if KOReader's menu last used its "login without
  password" option (`-n`).
- `status`/`stop` read the port from `/proc/<pid>/cmdline`, so a server started
  by KOReader's own menu is recognised and stopped identically.
- Port choice: `sshPort` (2222) first, then the standard SSH port **22**, then
  `sshPort + 1` upward. On this device KOReader owns 2222 and 22 is free, so a
  start would bind 22; the emulator has 22 taken by its management sshd, so it
  falls through to 2223 there.
- `stop` is a force stop: `pkill -TERM -P <pid>` for sessions, `TERM` for the
  server, `KILL` after a short grace period, pid file removed, firewall holes
  removed. Both `pkill` and `iptables` exist on this firmware.

### Force stop when the extension is disabled

`main.js` calls `ssh.sh stop-if-disabled` from `onDispose`. The script only acts
when `quick-tools` appears in `/var/local/kppmods/state/disabled.json`, and it
re-runs the stop detached (`setsid`) because the runtime tears down the
extension's commands right after dispose. A UI reload keeps the server up
because `disabled.json` is unchanged.

## Icons

`ssh-off.svg` (outline circle + terminal), `ssh-on.svg` (filled circle + white
terminal), `reload.svg` (outline circle + circular arrow). The active variant is
selected through `iconOn`.

Bug found while testing: `iconOn` was **not** qualified with the package id by
the host (only `icon` was), so `resolveIconSource('ssh-on')` returned undefined
and the button rendered without any icon while the server was on. Fixed in
`ui/host/contributions.js` (qualify `iconOn` the same way as `icon`).

## Fallback: no KOReader installed

If `<koreader>/dropbear` is missing (the emulator), the script falls back to a
standalone server: system dropbear, KOReader's key file mirrored into
`/dev/quick-tools-ssh/` (root-owned `0700`), own host key. This is where the
`-D`/permission findings below apply.

## Why the mirror is needed in the fallback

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

### Which dropbear binary runs (fallback mode)

Stock firmware does not ship one: on the real Kindle `/usr/sbin/dropbear` and
`/usr/bin/dropbear` do not exist, and the only server is KOReader's
`/mnt/us/koreader/dropbear` (v2026.92). KOReader mode always uses that binary;
the fallback mode tries `/usr/sbin/dropbear`, `/usr/bin/dropbear` and `PATH`,
and uses our own `$state/host_ed25519` when `dropbearkey` exists (emulator) or
`-R` with `cwd=$state` otherwise.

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

Real-device checks (2026-11-13):

```
# KOReader-managed mode (its server was running on 2222)
ssh.sh status           -> running 21034 2222        (pid from KOReader's pid file)
ssh.sh start            -> running 21034 2222        (no-op, same process)
ssh.sh stop-if-disabled -> no output, rc=0           (not in disabled.json)

# port preference with the real state (2222 busy, 22 free)
port_in_use 2222 -> busy;  port_in_use 22 -> free;  choose_port 2222 -> 22

# a real KOReader dropbear bound to 22 with the KOReader key (separate pid file,
# KOReader's own 2222 untouched), then removed again
ssh -p 22 root@<kindle-ip> id -> port22-login-ok as root

# standalone fallback on the emulator (22 busy there -> next free)
start with 2222 free -> running <pid> 2222
start with 2222 + 22 busy -> running <pid> 2223   (port file 2223)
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
- `kppmods/ui/host/contributions.js`: `iconOn` is now qualified with the package
  id like `icon` (icon-swap fix).

Runtime state: `/tmp/dropbear_koreader.pid` (KOReader's pid file, shared),
`/dev/quick-tools-ssh` (fallback mirror + pidfile, tmpfs),
`/var/local/kppmods/quick-tools` (logs, port, fallback host key/keys).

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
  The sheet's touch was exercised only in the emulator; on the device the actions
  were driven through `kppmod --request action` (identical script and arguments
  as the buttons) and the icons were verified from read-only framebuffer
  captures.
- Stopping the live KOReader server on the device was not exercised because the
  deploy connection runs through it; the same force-stop path was verified on
  the emulator.
- Stopping sessions is immediate (`pkill -P` + `SIGKILL` after a grace period),
  so an active SSH client is disconnected when the button or a disable stops the
  server.
- Port choice is `sshPort` (2222) then **22** then `sshPort + 1` upward. On this
  device KOReader owns 2222 and 22 is free, so the button binds 22 once
  KOReader's server is stopped; binding 22 with KOReader's dropbear and logging
  in with the KOReader key was verified with a separate temporary instance.
  Starting while KOReader's server is already up is a no-op, so the switch from
  2222 to 22 happens on the next real start.
