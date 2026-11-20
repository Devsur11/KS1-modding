# 2026-11-20: KPM live operation pop-up

## Request and evidence

Replace the bottom activity/log panel with a pop-up for direct KPM operations,
excluding search, refresh and launch. Finish must appear only after completion;
logs must update live. Baseline deployed1.1.1 only returned logs on completion.
Inspection: extension.exec resolves only on completion; native commandResult also
omits stdout/stderr while running. Merely moving the panel would not stream logs.

## Implementation

Candidate1.2.0 removes the bottom activity section. Native toolkit Overlay hosts
an outlined white progress panel with scrollable auto-follow output and success/
failure status. Finish appears after completion (also on failure), dismisses only
the pop-up and cannot dismiss an active command. Shared client state preserves it
across route remounts. Install/reinstall, uninstall, add/remove repo, upgrade,
version and help use it. Both list refresh and KPM index update are excluded,
along with search and launch, interpreting the user's refresh exclusion broadly.

Extension-only solution avoids a framework/native rebuild: progress.sh redirects
merged command output to a private per-invocation runtime log, executes the
existing validated kpm.sh, returns output and original exit status, then removes
the log on exit. Client reads the latest64KiB with tail, first after250ms then
one second after each completed read. Reads never overlap. Final broker output
is authoritative. Failed polls do not fail the operation; completion/error stops
polling and ignores late reads. Original confirmations/locking/routes unchanged.
No failed implementation was deployed. Polling cannot force KPM itself to flush
buffered output. Abrupt process termination may leave a uniquely named runtime
log until reboot; normal exit/signals clean it. Reading does not use KPM CLI.

## Validation

Windows Node26, local only, from kppmods:

```
node tools/check-kindle-package-manager.cjs
node node_modules/eslint/bin/eslint.js extensions/kindle-package-manager tools/check-kindle-package-manager.cjs
python tools/packaging/package.py kindle-package-manager .cache/kpm/staged-progress-popup
git diff --check
```

Passed. Added controlled polling regression: output visible while busy, no early
Finish dismissal, failed completion retained, late read cannot overwrite final
output, timers stop, refresh/launch do not poll or open progress. Existing SQL,
validation, lifecycle, More press, pagination and centering checks pass. Format
checks applied. Staged helper included. No real KPM mutation or device write,
click, navigation or screenshot. Native overlay layout/autoscroll and actual
KPM output flushing remain unverified on the real screen.

## Deployment and rollback

Not deployed; explicit fresh device-write permission required. No backup created.
Deployed1.1.1 remains unchanged. Stage .cache/kpm/staged-progress-popup includes
new scripts/progress.sh as well as main.js/manifest: a future targeted deployment
must copy the helper too, take a fresh1.1.1 backup and regenerate runtime links
because the helper is a new payload path. Restore that fresh backup and links
with permission to roll back. Prior backup references in the polish note apply
to older versions only. Unrelated emu-home2.png deletion untouched.

Nested code commit: ccf7153.

## Authorized deployment

User explicitly requested deploy. Installed1.2.0 code ccf7153 on2026-11-20,
backup timestamp20261120-213921. PC backup (tar listing validated):
backups/kindle-kpm-progress-20261120-213921.tgz. Device backup:
/mnt/us/.eink-sdk-backup-kpm-ui-20261120-213921, contains previous1.1.1 extension,
links and state. This is the preferred rollback for this update.

Reproducible targeted script .cache/kpm/deploy-progress-popup.sh, run via WSL
FedoraLinux-44. Copies bundled main.js, manifest and scripts/progress.sh; adds
exact file entry to existing kppmods.links only if missing, then activate/start.
New helper is present in runtime, /usr/bin/tail executable verified. No other
package/enablement/native/toolkit changes. Upload staging folder
/tmp/kppmods-kpm-ui-20261120-213921 remains. Runtime README not recopied.

Device/runtime hashes equal staged payload:
main.js 0cec4bdaa5cece637232084fa05fa83ef62522b151825eebee6443dea6319f3f
progress.sh d47b3cbb2fc3dcb5a39c4f7d3fdb39f08e545d1e6af6fa8ed07082c80100b292

Final progress-final-status.json: operation_pending=false, pending_jobs=[],
zero native errors in kppmainapp/statusbar; KPM1.2.0 in active config. Before/after
list enablement unchanged. Initial transient pending state resolved normally.
Attempted kppmod state was an unsupported read-only command (no device change);
status/list used instead. No claim of ui:ready based on that failed command.

Read-only framebuffer .cache/kpm/progress-deployed-screen.png inspected: Home
visible after reload, stock tabs present. This does not verify KPM pop-up layout,
live logging or Finish on native screen. No clicks/navigation or KPM operations
were executed. Interactive verification remains with user under prior stop rule.
Rollback with explicit permission: restore extension, links and state from fresh
backup, then activate/start. No rollback needed during deployment.
