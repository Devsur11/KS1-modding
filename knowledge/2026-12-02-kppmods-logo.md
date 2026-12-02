# KPP Mods scriptlet logo — 2026-12-02

User requested a Bezos caricature holding a `Do not cross` sign and an
Amazon-style `scamazon` wordmark. Created with the built-in imagegen tool and
saved to `assets/kppmods-scamazon-logo.png`. Original retained in local Codex
generated-images storage. No Kindle writes or launcher changes.

Visually inspected generated output: recognizable caricature, exact
`DO NOT CROSS` and lowercase `scamazon` text, orange warning sign and smile
arrow, black outlines on white. Small launcher-size readability and real e-ink
appearance are unverified. No failed variants. This is a new local asset,
so no prior asset backup or rollback is needed. Deployment requires separate
explicit device-write approval.

## Embedded scriptlet icon

Follow-up request: include the image in the scriptlet using the Kindle Modding
Wiki. The [Scriptlets page](https://kindlemodding.org/kindle-dev/scriptlets.html)
documents `# Icon: data:image/png;base64,...`. Confirmed against upstream
`sh_integration` sources: `utils/utils.c` reads the first six lines with a
dynamically growing buffer; `extractor/main.c` decodes embedded icons into the
scriptlet's `.sh.sdr/icon.png` and registers that thumbnail.

Added the unchanged PNG as a single base64 comment on line 4 of
`kppmods/packaging/opkg/kppmods.sh`. Code commit in the nested repository:
`52f89ff734306d96fe355a140c81db0dfb9286a2`. The resulting scriptlet is
1,645,982 bytes. No external icon payload path is needed. Existing CMake,
IPK postinst and direct-copy deploy already carry this scriptlet and copy it
to `/mnt/us/documents/kppmods.sh`; no packaging changes were necessary.

Validation: removed the new metadata line in memory and compared with Git HEAD
before committing: executable launcher body unchanged. Base64 roundtrip SHA-256
matches `assets/kppmods-scamazon-logo.png`:
`2778fd55375251c01d1a1956e833edacfefe78f916a8fdca265e364832b0b471`.
`sh -n` passes in WSL and on the real Kindle via stdin (no execution or files).
No failed implementation attempts. Reproduce the syntax-only device check:

```sh
ssh -i ~/.ssh/id_ed25519_kindle -p 2222 -o BatchMode=yes root@<kindle-ip> \
  'sh -n' < /mnt/c/Users/<you>/Desktop/kindle-modding/kppmods/packaging/opkg/kppmods.sh
```

Existing device launchers copied read-only into local ignored backup directory
`backups/kppmods-icon-20261202/`: `library-kppmods.sh` and `payload-kppmods.sh`.
Proposed installation updates `/mnt/us/documents/kppmods.sh` and its persistent
source `/mnt/us/.eink-sdk/usr/share/kppmods/kppmods.sh` without launching either
or reloading the runtime. Approval is pending. On-device indexing, generated
thumbnail and visible library appearance remain unverified. Rollback would
restore these two saved launchers after explicit device-write approval.

Backup transport failure: Windows and WSL `scp -O` both disconnected with
connection resets. Read-only `ssh 'cat <path>' > <local-backup>` in WSL
succeeded for both launchers (339 bytes each); both backup SHA-256 values are
`84939a8bc67ecced3cef9bff853c877c7758b651b45291860183fe402c79f282`.
Use plain SSH streaming for a later approved copy if SCP remains unavailable.

## Approved installation and decoder performance failure

User approved installing both launcher copies without execution. Rechecked
both existing launcher checksums against the backups, then streamed the prepared
PNG scriptlet through SSH into the persistent payload, checked its SHA-256 and
`sh -n`, and copied it to the library launcher. Both installed copies match:
`9728946f86d51eb76ee96b156a3d9c9ee8fa397de53ebe28420963cfe69453cd`.
No launcher execution, KPP reload, UI navigation or cleanup was performed.

Automatic indexing created `/mnt/us/documents/kppmods.sh.sdr/icon.png`, but its
size grew slowly (4,096, 8,192, 24,576 and 45,056 bytes observed), far below
the 1,234,208-byte source. Therefore installation checks passed but thumbnail
extraction is incomplete and the visual goal is not verified. Upstream
`extractor/main.c` calls `strlen(header.icon)` on every base64 loop iteration;
this is consistent with the very slow decoding of a large data URI. The exact
installed extractor binary was not analyzed, so attribution to that loop is an
inference. The initial full-resolution PNG embedding is a failed practical
approach; do not describe it as a verified icon installation.

Read-only framebuffer artifact:
`kppmods/.cache/kppmods-icon/installed-screen.png` (raw copy alongside it).
It shows Home, with no KPP Mods tile visible in the current Recently added row;
no clicks were issued. `/etc/upstart/scanner.conf` identifies the stock scanner
job; restarting it has not been authorized or performed.

Prepared a compact candidate locally: saved the original PNG as JPEG quality
85 with System.Drawing, retaining the original dimensions/content (no generative
edit). `assets/kppmods-scamazon-logo.jpg` is 177,764 bytes, SHA-256
`2fbdfc8235b41206dc5f992cae79ce6b60469245e7998487a80fa3f7f328db4a`.
Updated local header MIME to `data:image/jpeg;base64,` and validated decoding
against that JPEG and local `sh -n`. Nested code commit:
`fcc126b67ba3f9cd530218af5f13f0fff67e2db3`. Candidate scriptlet checksum:
`5af854f8b5d408b824a7d004ffba52d18b1edd52f7c5be3074ff4010d63dce2b`.

The compact candidate is **not deployed**. Request fresh explicit approval to
replace both launcher copies and restart only the stock scanner so it can
re-index the smaller image. Do not silently reload KPP or delete generated
device files. Pre-icon backups above remain the rollback reference.

## Final generation prompt

Use case: logo-brand. Create a polished square logo/icon for a Kindle KPP Mods
scriptlet. A recognizable satirical caricature bust of Jeff Bezos, bald head,
characteristic face and slight smile, holds a bold warning sign reading exactly
"DO NOT CROSS" in large highly legible uppercase lettering. Under the
portrait/sign put a prominent lowercase parody wordmark reading exactly
"scamazon" (s-c-a-m-a-z-o-n), with Amazon-inspired rounded bold black typography
and a curved orange smile-arrow underneath. Composition: compact centered
emblem, strong silhouette, generous clean white margin, portrait in upper half,
warning sign across chest, wordmark at bottom. Style: crisp editorial caricature
rendered as flat logo illustration with thick black outlines and simple shapes,
black and white with restrained Amazon-orange accents. Optimized for Kindle
e-ink: high contrast, no fine detail or gradients, text and expression easily
readable when reduced. White background. No additional text, no mockup, no
watermark. This is obvious satirical parody, not an official corporate mark.
