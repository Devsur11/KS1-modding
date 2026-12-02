# Clear KPP crash data scriptlet — 2026-12-02

## Symptom and observed evidence

The user requested a scriptlet to remove accumulated crash diagnostics: one
file type in `/mnt/us` and two in `/mnt/us/documents`. Read-only SSH to the
configured real Scribe found these naming formats:

- `/mnt/us/Indexer_Dump_<decimal timestamp>.txt` (10 files).
- `/mnt/us/documents/Dec_02_18.59.04_2026.txt` and other dated summaries (9).
- `/mnt/us/documents/Dec_02_19.59.28_2026.tgz` and other dated archives (54).
- Matching dated `.sdr` folders containing library reading metadata (13).

The text report begins with an HTML `Summary of logs/ccdb` title and references
its companion archive. An archive listing showed a `dmcc.<pid>/` root,
diagnostic databases/logs and copies of the indexer dumps. Raw report contents
were not saved or committed; they contain personal library/account data.

## Producer and limits of diagnosis

Read `/usr/bin/dmcc.sh`: it sets `DDST=/mnt/us/documents`, obtains `DATENAME`
using `date +%b_%d_%H.%M.%S_%Y`, creates `.tgz` and HTML summaries (published as
`.txt`), and invokes the indexer's `dumpIndexerState` property. This explains
the three report types. These are stock diagnostic collector outputs, not
proven exclusively attributable to KPP crashes. The triggering crash/caller
was not diagnosed. Cleanup does not prevent new diagnostics.

## Implementation

Workspace code commit: `9d3e511f1b4abfb417ae30eee0967b8d142830d8`.
No nested checkout changes.

- `clear-kpp-crash-data.sh`: POSIX/BusyBox-compatible scriptlet, launcher title
  `Clear KPP crash data`; default invocation deletes matching reports.
- `--dry-run`: lists the same matches without writing to the device.
- Matches only numeric indexer dump suffixes and the exact stock dated report
  format in the two fixed top-level directories. Removes dated `.sdr` folders,
  including orphaned sidecars; ignores symlinks, ordinary book names, unrelated
  archives, and directories pretending to be report files. No broad `*.txt` or
  `*.tgz` deletion. Filename-based identification means a user file deliberately
  named exactly like a collector report would also match.
- No service restart, firmware modification, UI input, log creation or library
  database changes. Output goes to stdout (the KPP app launcher captures stdout
  in its existing `app.log` when the installed scriptlet is tapped).
- `tests/test-clear-kpp-crash-data.py`: temporary local fixtures exercise actual
  deletion, exclusions, sidecars, symlinks, preview and repeat invocation.

## Validation and reproducible commands

Local validation passed:

```powershell
wsl -d FedoraLinux-44 --exec python3 /mnt/c/Users/<you>/Desktop/kindle-modding/tests/test-clear-kpp-crash-data.py
```

Real Kindle read-only preview passed (exit 0):

```sh
# Run inside WSL. Input redirection reads the local script; no device file is created.
ssh -i ~/.ssh/id_ed25519_kindle -p 2222 -o BatchMode=yes -o ConnectTimeout=10 \
  root@<kindle-ip> 'sh -s -- --dry-run' \
  < /mnt/c/Users/<you>/Desktop/kindle-modding/clear-kpp-crash-data.sh
```

Result: `Dry run: 86 report files/sidecar folders; nothing deleted.`
Initial investigation performed no device writes. Following explicit user
approval, the scriptlet was installed as recorded below. Real-device deletion
and library visibility remain unverified; no UI actions were performed.

## Failed approaches

- Initial Windows SSH attempts failed while SSH was disabled; user enabled it,
  after which the configured address/port/key worked. No defaults were changed.
- Git Bash syntax check failed with an MSYS named-object permission error in
  the sandbox; WSL shell syntax and fixture checks passed instead.
- PowerShell `Get-Content -Raw ... | ssh ...` appended a CR-only trailing line.
  All 86 preview entries printed, then `sh: \r: not found` produced exit 1.
  Retried via WSL native input redirection: clean exit 0. Use the command above.
- Local Git writes needed sandbox escalation; explicit paths were staged so
  the unrelated existing deletion of `emu-home2.png` was excluded.

## Installation, backups and rollback

Installed destination: `/mnt/us/documents/clear-kpp-crash-data.sh`.
The user explicitly approved installation without running cleanup. Read-only
inspection confirmed the destination was absent. The local pre-install record
is `backups/clear-kpp-crash-data-20261202/pre-install.json`; no existing device
file was replaced and no device-side backup was created. Installation used:

```powershell
scp -O -i "$env:USERPROFILE\.ssh\id_ed25519_kindle" -P 2222 -o BatchMode=yes -o ConnectTimeout=10 clear-kpp-crash-data.sh root@<kindle-ip>:/mnt/us/documents/clear-kpp-crash-data.sh
```

Read-only checks on the installed file passed `sh -n` and `--dry-run` (86
matches; nothing deleted). SHA-256 matched the local source:
`466876c1f711236067312b7cf03f66f9fbb3e3ba57f0853d6981e09c381ca78c`.
The launcher header is `Clear KPP crash data`; actual library display was not
inspected and the scriptlet was not launched. No runtime reload was needed.

AGENTS.md requires explicit permission for any subsequent device writes,
including running deletion or removing the installed file. Before running
deletion, copy any reports the user wants
to retain to local ignored backup storage: the script deletes permanently and
has no undo. Removing the installed scriptlet would undo installation only;
restoring deleted diagnostics requires a pre-cleanup backup. Neither current
runtime nor native toolchain is involved.
