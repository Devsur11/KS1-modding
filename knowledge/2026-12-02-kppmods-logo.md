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

This is the original square-logo prompt. The portrait revision is recorded below.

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

## Compact installation completed; portrait-cover follow-up

User explicitly approved the compact JPEG update and stock scanner restart.
Installed both copies of the `fcc126b` scriptlet with SHA-256
`5af854f8b5d408b824a7d004ffba52d18b1edd52f7c5be3074ff4010d63dce2b`,
checked syntax, then ran `initctl restart scanner` (PID 31700). No KPP launcher
execution, cleanup, KPP reload, UI clicks or extra device-file deletion.

The scanner completed extracting `.sh.sdr/icon.jpeg`: 177,764 bytes, SHA-256
`2fbdfc8235b41206dc5f992cae79ce6b60469245e7998487a80fa3f7f328db4a`.
Read-only catalog query confirmed `KPP Mods` uses that exact thumbnail path.
Framebuffer `kppmods/.cache/kppmods-icon/compact-screen.png` visibly shows the
Bezos/DO NOT CROSS image on the first Home Recently added tile. However, the
square image makes a short tile and the stock title strip obscures its bottom
scamazon wordmark. User requested full book height and uncropped text.

Prepared a new portrait cover with built-in imagegen, using the original square
PNG as the edit reference: `assets/kppmods-scamazon-cover.png` (1024x1536).
Visually verified exact DO NOT CROSS/scamazon lettering, orange arrow and blank
lower quarter. Encoded as quality-85 JPEG for the scriptlet:
`assets/kppmods-scamazon-cover.jpg`, 160,894 bytes, SHA-256
`f4aa73c56453011130fbf1a645d9d6d8373b112eba422360b5b508b7e453a614`.
Embedded JPEG roundtrip and local `sh -n` pass. Local scriptlet commit:
`12d2f4b5397163548c8029f67de530821762dcf8`; SHA-256
`50c443d73b3aa77d42b11893786c9a110c499bd3cb8af6ed8a8ca95cfe984509`.

Portrait candidate is not yet installed: fresh approval needed before replacing
both launcher copies. Actual portrait tile fit remains unverified. Do not
restart scanner again without approval; normal indexing should see a file copy.
Keep the original pre-icon rollback backups referenced above.

### Portrait edit prompt

Edit target: the attached square KPP Mods logo. Make a portrait book cover with
2:3 width:height aspect ratio, suitable for a Kindle Library cover tile. Preserve
the existing caricature, DO NOT CROSS sign, exact lowercase scamazon wordmark,
orange smile arrow, black outlines and white background. Do not redesign or
remove any part of the existing artwork. Recompose only by fitting the entire
original square artwork inside the portrait white canvas, occupying the upper
78% of the cover with small side margins. Keep the entire scamazon wordmark and
orange arrow well above the bottom 18% of the cover. The bottom 18% must be
completely blank white reserve for the Kindle's black title overlay, no image
content and no text in that reserve. Maximize the illustration within the usable
upper area. No new text, no frame, no shadows, no mockup. Output a single flat
portrait book cover image.

## Portrait installation verified

User explicitly approved installing the prepared portrait in both launcher copies.
Read-only precheck confirmed the installed compact scriptlet checksums and scanner
PID 31700. Before deployment, streamed both current files into local ignored
backup `backups/kppmods-icon-20261202/pre-portrait-launchers.tar`; verified its
two members. This backup restores the previous square JPEG version, while the
original two 339-byte backups restore the pre-icon launcher.

Streamed the portrait scriptlet to the persistent payload, verified SHA-256
`50c443d73b3aa77d42b11893786c9a110c499bd3cb8af6ed8a8ca95cfe984509`
and `sh -n`, then copied it to `/mnt/us/documents/kppmods.sh`; both installed
files matched. Normal automatic indexing completed without another scanner
restart. `.sh.sdr/icon.jpeg` is 160,894 bytes and matches portrait JPEG SHA-256
`f4aa73c56453011130fbf1a645d9d6d8373b112eba422360b5b508b7e453a614`.

Read-only framebuffer `kppmods/.cache/kppmods-icon/portrait-screen.png` visibly
confirms a full-height portrait KPP Mods cover on Home's Recently added row,
aligned with adjacent book tiles. Bezos, DO NOT CROSS, the complete scamazon
wordmark and arrow are all visible above the black KPP Mods title strip.
No UI actions, scriptlet execution, cleanup, service restart or runtime reload
were performed for this portrait deployment. No failed attempts in this step.
Library-tab display and reboot persistence were not separately inspected.

Final nested code commit remains `12d2f4b5397163548c8029f67de530821762dcf8`.
Subsequent framework builds/deployments use the committed portrait metadata.
