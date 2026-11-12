# Workspace folders and adding books — read-only investigation

User reports missing folder-creation control and requests a firmware switch for
moving books into Workspace. No device writes, actions, patch or deploy performed.
SSH to the fixed real target refused connections on Nov 12; both Windows and WSL
attempts failed. Live action lists and current gate values are therefore unknown.

## Confirmed local evidence

- `extensions/workplace-tab/main.js` only retitles `chrome.notebook.button` to
  Workplace. It does not implement or remove creation controls.
- Cached firmware already includes create-folder dialogs, native handlers,
  AddToWorkspaceDataProvider, MoveLibraryItemWithinWorkspaceDataProvider and
  asset-backed folder tables. Missing implementation is not established.
- Hermes function15201 `renderNotebookMenu` creates notebook/folder menu entries.
  Filter15202 hides the folder entry inside NOTEBOOK_IN_FOLDER only when
  NotebookService.enableSubfolderFeature() is false. Wrapper7281 calls the
  NotebookDataProvider method. Native method0x21a47fe is `movs r0,#1; bx lr`:
  subfolders are already enabled in this cached build. That gate is not a useful
  patch candidate here. Do not infer it explains the user's screen.
- Function7445 `handleCreationMenuActions` selects legacy vs Ignite handling via
  isNotebooksRearchitectureEnabled. The deployed Quick Notes extension enables
  that rearchitecture, so the legacy menu alone cannot diagnose the live view.
- Stock create-folder actions exist as `com.amazon.notebooks.action.create_folder`,
  `com.amazon.ignite.notebooks.action.create_folder`, and legacy plural
  `com.amazon.notebooks.actions.create_folder`. Preserve the correct route; these
  are not interchangeable strings. Actions-header handling uses stock intents.

## Concrete book-to-Workspace gate

Native FeatureChecker feature **33** is **AddToWorkspace** in this cached build.
Constructor0x257f418 calls capability predicate0x257b610; CBNZ at0x257f41c
selects the enabled-default branch0x257f434. String loads verified locally:
0x257f420 -> empty default;0x257f436 -> `enabled`;0x257f440 -> `AddToWorkspace`.
ID33 is assigned at0x257f470. This is the same predicate used by the Quick Notes
defaults, but is a separate feature and was not changed by the existing patch.

`ksdk::library::util::UCMUtils::AddLibraryItemEnabled` at0x225c938 checks its
FeatureChecker pointer, then queries ID33 (movs r1,#33 at0x225c946); false/null
returns false. LibraryViewModelImpl::GetAddToWorkspaceEnabled0x223ec2c reads its
stored enabled byte at offset256. Another backend message explicitly says
`EnableAddToWorkspace feature flag is disabled, will not emit LibraryAssetParentUpdatedEvent`.
Thus a JS-only visible-button override can leave native behavior gated.

Hermes19299 `isAddToWorkspaceEnabled` queries
NativeModules.CloudDriveDataProvider.isAddToWorkspaceEnabled; useFeatureChecker
19300 exposes it as `AddToWorkspace` and returns false when no wrapper exists.
The firmware has native item-fetching, selection/commit and move-within-workspace
providers, and parent-folder metadata plus sync observers. Presence is confirmed;
successful client initialization, eligible book types and cloud sync are not.
Do not enable WorkspaceMigrationToFastSync or notebook metadata migration as a
substitute: they are distinct data/sync features with broader effects.

## Remaining diagnosis and next verification

The AddToWorkspace default is a concrete patch candidate, not yet a tested fix.
Folder creation's exact live suppression remains unresolved. Once SSH is
available, inspect existing logs and a read-only framebuffer copy, identify the
active Workspace UI and its supplied creation intents, and inspect existing
configuration/depth/root/backend state without executing actions. Determine
whether the missing control is the whole action header, its menu, or one entry.
Only then design a narrow override or route fix; test folder creation, adding a
book, moving/removing it, local persistence and disable/reload on emulator before
requesting permission for a real-device deployment.

## Reproduction and private artifacts

Reused `~/kindle-plus.hasm`, `~/quick-notes-native` and local cached KPPMainAppV2;
no slow firmware download or emulator startup needed. Use Bootlin objdump with
`-d -M force-thumb --start-address=... --stop-address=...`; omitting force-thumb
misdecodes this code. Addresses and IDs are evidence for this build only.
Private local scripts under `kppmods/.cache/home-quick-notes/`:
workspace-ui.py (summarizes matching Hermes functions), workspace-functions.py
(extracts function IDs), workspace-refs.py (PC-relative string references),
workspace-defaults.py (verifies feature string literals), workspace-check.sh.
WSL scripts written by PowerShell may need CRLF normalization; prefer Python
for analysis. No backup needed because device was never modified.

## Live follow-up after SSH enabled — Nov 12

Read-only SSH succeeded. KPP PID12747, runtime.smJeZk, Quick Notes1.1.0 active,
zero native errors, no pending jobs. `workplace-tab` is now disabled in existing
state; stock footer nevertheless says Workspace, so the label is no longer
evidence of that extension affecting the screen. fake-registration remains
disabled. Registration service `isRegistered` returns1; do not propose fake
registration as the real-device remedy.

Read-only framebuffer streamed to the PC, no device screenshot files or input.
Initial screen was KOReader. User manually opened stock Workspace. The resulting
screen shows two notebook items, no large plus creation tile, no folder button,
and Downloaded/Notebooks filter shortcuts. Agent initially misread these as
active filters; user explicitly clarified all filters were cleared. Therefore
active user-selected filters are NOT established as the cause. Private image:
`.cache/home-quick-notes/workspace-live.png`.

Read-only SQLite aggregate queries: Nodes has1 NOTEBOOK and1 QUICK_NOTES among
existing library content; Folders count1. Counts do not prove a particular folder
is valid or identify the current internal view configuration. Existing rearch
and backfill marker files are present. No notebook data was changed.

### Verified actual patch coverage

Read only2 bytes at each known location in `/proc/<KPP PID>/mem`, using dd as an
input reader and stdout transport:

| Location | Bytes | Meaning |
| --- | --- | --- |
|0x257ec5c|0ee0|existing NotebookTabRearchitecture RAM patch active|
|0x257faca|0be0|existing UCM-QN RAM patch active|
|0x257f41c|50b9|AddToWorkspace original conditional branch remains|

This proves ID33 was not patched; it does not itself prove the live feature
lookup result, which could also be overridden by stock runtime configuration.
No relevant ID33 lines remained in the current existing log selection.

### Exact creation tile and action generation located

Cached NotebooksModel uses global std::string0x3253708 containing
`NOTEBOOKS_PLUS_BUTTON_PLACEHOLDER_UUID` (initialized0x11e08ca). References:
-0x2385172 reads context configuration byte3; requires255 at0x2385174 before
 adding the plus placeholder at0x2385188 during ReloadFilters.
-0x23859f8 checks the same byte before adding it at0x2385a10 during model setup.
-0x2384c48 constructs the tile's action list. Three exact action strings were
 verified through narrowly bounded reads of existing std::string objects:
  -0x3253550: `com.amazon.notebooks.action.create_notebook` (first action).
  -0x3253448: `com.amazon.notebooks.action.create_folder` (after registration check).
  -0x32534f8: `com.amazon.notebooks.action.add_from_library` (also checks config byte3).

RTTI/vtable analysis of cached executable resolves context virtual slot76 to
0x231e5b2 ->0x235eb90, returning inner-context+8 (configuration). Slot112 is
0x231e5d0 ->0x235eba8, returning inner-context field284 (customer-info provider).
Its virtual slot16 is IsRegistered: the default NullCustomerInfoProvider vtable
0x30e9210 slot16 ->0x23f7d70 logs that exact method and returnsfalse. This is a
default fallback class, NOT evidence that the live context uses it. Real account
registration is separately confirmedtrue. Do not conflate those two facts.

The precise native configuration condition suppressing the tile is established;
the semantic meaning and live value of byte3 are still unresolved. It was first
suspected to be a filter field, but this has NOT been proven. No dedicated
disabled subfolder switch or missing folder implementation has been established.
AddToWorkspace ID33 remains the concrete separate enablement candidate; tests
must establish whether it also restores the tile or requires a separate UI fix.

### Privacy boundary and remaining work

Automatic approval review rejected a proposed full KPP heap stream because it
could expose private content, credentials or sessions. That scan did not run.
Do not bypass it with another broad read. Continued analysis used cached firmware
only, plus the already permitted narrow code/action-name reads. No raw process
heap was downloaded or saved. Resolve configuration semantics statically or use
a narrowly scoped stock read-only interface before considering an emulator test.

Private analysis helpers additionally include workspace-screen.py,
workspace-memory.py, workspace-action-strings.py, workspace-context.py,
workspace-policy.py, workspace-plus-global-refs.py and workspace-disasm.py.
`workspace-context-live.py` was the rejected proposal; do not execute it.
The disassembly helper tracks simple PC-relative LDR/ADD pairs only; it can
misinterpret literal pools or stale register tracking. Verify findings against
surrounding disassembly and ELF relocations. Root GOT base for this build:
0x31d5000. No firmware patch, emulator change, deployment or device action was
performed during this follow-up.

## Further static tracing — Nov 12

Continued entirely against the cached executable, except one narrow read-only
query of existing `/var/log/messages` for customer-info initialization diagnostics
(no matching lines). No device writes, input, heap reads, or emulator changes.

### Customer-info dependency traced beyond the null fallback

- Real provider RTTI `ksdk::ignite::customer_info::CustomerInfoProviderNative`:
  vtable address point0x30e54b4, IsRegistered slot16 ->0x231f5c0.
  It checks callback pointer at provider+4; absent callback returnsfalse.
  Present callback forwards to its virtual slot16. Thus the null fallback is
  not the only possible registration failure, but no live failure is proven.
- Concrete `kpp::ignite::providers::customer_info::CustomerInfoProviderCallback`
  RTTI0x31c3890, vtable0x30eca1c, slot16 ->0x24d1b6c. This method reads a
  synchronized object at callback+64 and returns its queried value. Do not
  label the underlying service/function without resolving its trampoline.
- Bridge provider-installation method0x230ad50 constructs the real native
  provider at0x230adda (constructor0x231f830), then calls0x231ee3c at0x230adfa;
  that wrapper calls inner-context shared-pointer setter0x235f5e4 at0x231ee60.
- Installation requires bridge initialized byte+5. Otherwise diagnostic is
  `Cannot set CustomerInfo provider because Ignite is not initialized`.
  This is a concrete initialization dependency, not evidence the dependency
  failed on the real device. No such line survived in the queried log.

### Creation-tile configuration is broader than a selected screen filter

Context constructor0x23605a4 calls0x235eb42 with destination inner-context+8
at0x23605d2. That routine copies the first25 configuration bytes plus four
string members. The byte checked by the plus tile is therefore supplied as
part of this backend configuration, not simply read from the screen's filter
chips at the tile-generation site.

BuildSyncManagerCreatorArgs0x235ec5c also reads this same byte (inner+11 at
0x235ecb0), compares it to255 and enables output option+16. Adjacent bytes are
likewise compared to255 for other sync options. This supports interpreting
it as a configuration/capability value rather than assuming a UI filter.
Its exact field name, source policy and live value remain unresolved. Do not
patch its comparison blindly: it has effects beyond the creation tile.

AddToWorkspace feature33 still writes a different configuration field (+38
in its own settings object), so no direct equivalence to the tile byte has
been established. A controlled emulator test of33 should check the plus tile,
create-folder action and book selection separately, and should not combine
an unconditional tile override with the feature test.

Private reproducible helpers added: workspace-callers.py (decode Thumb BL
references in cached ELF), workspace-customer.py, workspace-callback.py,
workspace-provider-name.py and workspace-config-strings.py. Confirm candidate
references with Bootlin objdump; raw instruction scanning can hit literal data.

## Continuation checkpoint — Nov 12, after 17:45 (for compaction)

Task remains READ-ONLY investigation of missing stock Workspace creation tile /
folder button and a switch for adding books. No Workspace patch, device write,
reload, input, emulator test, deploy or commit has occurred. User asked for
progress and then explicitly requested this checkpoint. Preserve prior unrelated
changes, including deleted emu-home2.png. Plugin display rename is still only in
uncommitted nested source; do not conflate with current investigation.

### Newly verified: configuration byte3 is a boolean capability

Exact conversion routine0x231caf4 takes source feature structure r1 and produces
context configuration r0. At0x231cb18 it loads source+6, negates it, and stores
configuration+3 at0x231cb1c. Thus source true1 becomes0xff; false0 becomes0.
The plus tile's255 comparison is a capability check, not a selected-filter enum.
This supersedes earlier uncertainty about whether255 meant an all-filters value.
The source field's semantic name and actual live value are still unconfirmed.

Startup chain verified:
-0x230a120 bridge initialization: source feature structure at bridge+4 passed
 to0x231caf4 at0x230a188; resulting configuration passed to0x231f300 at0x230a19a.
-0x231f300 copies configuration, constructs inner context via0x2360b7c at
 0x231f354; that calls0x23605a4. This constructor copies config into inner+8.
-Later updates also convert the feature structure via0x231caf4 at0x231df66,
 then call context virtual72 to apply it. Do not assume startup-only.
-The same byte3 still participates in sync creator arguments and other notebook
 behavior. Avoid unconditional tile comparison patching as the first remedy.

### Separate policy flag122 identified, NOT a proven fix

`kpp::mainApp::PolicyConfigResolver::IsPolicyActive`0x124e9d0 queries feature122.
FeatureChecker constructor at0x2580c32 calls predicate0x257ba80, picks between
weblab strings KINDLE_EINK_FEATURE_1428532 and KINDLE_EINK_FEATURE_1446324, then
names the feature LibraryRearchIgnitePolicy at0x2580c5c; ID122 at0x2580c8c.
Unlike11/33/53, this entry is not simply the same platform-enabled-default test.
Do NOT treat patching its CBNZ as enabling a boolean; it selects weblab names.

PolicyConfigResolver::ResolveIgnitePolicyConfig0x124e9e0 compares a supplied role
string (literal not decoded yet), selects via ARM trampolines:
-0x1482310 -> Thumb0x2353ed0 -> policy constructor0x2353af8.
-0x1483908 -> Thumb0x23536b4 -> policy constructor0x2353310.
These build enum->bool policy maps. ResetFrameworkForRole0x124bf7c logs
`policy ACTIVE for role=%s` or `policy INACTIVE for role=%s`.
This suggests profile/role policy relevance; it is NOT established as a Scribe
upgrade switch or the missing folder cause. Need trace mapping to source field6.
IsOGDevice0x124e9da is separate and does not by itself establish policy semantics.

### Useful distinction: access to notebooks versus tile capability

GetRequestedFeatures0x2360f34 decodes context configuration:
-byte2==255: log Enable actions requested.
-byte0==255 or byte9==255: Enable library requested.
-byte1==255: Enable notebooks requested (0x2360f8c diagnostic).
Therefore configuration byte3 (tile) is distinct from notebook access byte1.
Working Quick Notes/existing notebooks does not establish that byte3 is enabled.

### Current promising static lead: BridgeConfigurator capability slot

BridgeConfiguratorImpl RTTI0x31be2bc, real vtable address point0x30e532c.
Do not confuse RTTI references elsewhere with vtables; validate entries are code.
Its methods return shared_ptr/self via hidden return pointer r0 and this r1.
Object layout verified by constructor0x231d310:
 allocation+12 is actual object (vptr); feature block actual-this+12,39bytes.
Configuration method0x231d020 passes feature block this+12 at0x231d0ea.

Virtual slot48 ->0x231d592:
 movs r3,#1; adds r1,#4; strb r3,[r1,#14] at0x231d59a.
Thus sets actual-this+18 = feature-block+6: precisely the source boolean feeding
context byte3. It then calls0x231d43c (shared_from_this helper).
This is a strong mapping, but the API method name / owning caller is unresolved.

Other slot examples help identify the API:
slot20 ->0x231d524 writes this+12 = feature0 (library from conversion).
slot24 ->0x231d512 writes this+14 = feature2 (actions).
slot28 ->0x231d548 writes this+15 = feature3.
slot32 ->0x231d55a writes this+13 = feature1 (notebooks).
slot36 ->0x231d56c writes this+17 = feature5.
slot44 ->0x231d536 writes this+16 = feature4.
slot48 ->0x231d592 writes this+18 = feature6 (tile capability).
slot52 ->0x231d5a4 writes this+20 = feature8.
slot56 ->0x231d5b6 writes this+21 = feature9.
Remaining virtual methods include argument setters; do not infer names by order.

NEXT useful step: locate calls to BridgeConfiguratorImpl virtual slot48 using
hidden-return calling convention (r0 stack/result, r1 object, vptr from r1).
An unrestricted slot48 scan returned hundreds of unrelated interfaces and was
not useful. Filter by preceding `ldr r3,[r1,#0]` and return-object ABI, then trace
wrapper consumers and feature/policy conditions. AddToWorkspace33 remains the
already established separate book feature; no proven direct mapping to tile yet.

### Tools / practical details learned this continuation

Fast disassembly: avoid ELF symbol lookup on large ranges (very slow). Use raw
binary mode with same VAs (this build's relevant VA=fileoffset+65536):
`.../arm-kindlehf-linux-gnueabihf-objdump -D -b binary -m arm -M force-thumb --adjust-vma=65536 --start-address=0x... --stop-address=0x... ~/quick-notes-native`
This does NOT establish instruction boundaries in literal pools. Verify against
known function starts. Existing workspace-disasm.py still uses ELF and its simple
literal resolver can produce stale-register false strings; manually verify.

Additional private helpers under kppmods/.cache/home-quick-notes:
workspace-policy-callers.py, workspace-tramp.py, workspace-122.py,
workspace-byte3.py, workspace-policy-byte.py, workspace-context-constructors.py,
workspace-context-up.py, workspace-merge-callers.py, workspace-config-refs.py,
workspace-configure-refs.py, workspace-requested.py,
workspace-configurator-vtable.py (abstract type has no usable vtable match),
workspace-configurator-impl.py (validated real Impl vtable),
workspace-notebook-api-strings.py, workspace-slot48.py (too broad; completed).
No need rerun broad scans or read raw device data for this next static step.

One WSL read was blocked by automatic approval review usage limit until17:45,
not a safety determination. After local clock17:47, retry succeeded normally.
No bypass attempted. Earlier full-heap privacy rejection remains in force:
DO NOT RUN workspace-context-live.py or reconstruct broad heap export in chunks.
All tools in this continuation read cached firmware only; device untouched.

## Continuation — configurator defaults and caller audit (Nov 12)

All work in this continuation used the cached executable. No real Kindle access,
input, write, emulator change, deployment or commit occurred.

Verified BridgeConfiguratorImpl factory at0x231d310 clears its39-byte feature
block at allocation+24 (actual object+12) via memset0 at0x231d36c. The explicit
true default at allocation+40 /0x231d378 is feature16, not feature6. Therefore
feature6 / creation-tile capability defaults false in a newly constructed
configurator and needs an explicit request or subsequent configuration. This
is a factory default, NOT a measured live Workspace value or proven root cause.

A direct Thumb BL scan found one constructor caller at0x204f1ee, within
0x204f1a0. It creates a configurator, creates a bridge via0x2305298, then passes
both through0x204e8e8. That helper queues a callable at0x204ec74 via0x2043780.
The callable invokes configurator virtual12 at0x204ed44 and performs additional
virtual16 /8 setup. Its ownership and relevance to stock Workspace have NOT been
established. Do not assume it is the main app initialization path merely because
it is a constructor caller. Direct BL scanning misses indirect calls / BLX
trampolines and inlined construction.

Filtered virtual-slot48 scan still produces many unrelated interfaces. One match
at0x231da3e belongs to ApplyBridgeConfigurationArguments (context interface),
NOT the BridgeConfigurator capability setter. Avoid conflating equal vtable
slot numbers across different types. Narrow scans of0x2354000..0x235c000 and
0x124b800..0x124e000 found no obvious slot48 virtual request; that is not proof
that these paths never enable the capability.

The cached ELF has no useful exported BridgeConfigurator method names in its
symbol tables. Strings near0x2c1be29 describe configuration prerequisites
(app directory, database directory, marketplace id) but do not name feature6.
No dependency failure has been established from these strings.

New private helpers: workspace-slot48-filtered.py, workspace-policy-slot48.py,
workspace-configurator-callers.py, workspace-api-names.py,
workspace-elf-symbols.py, workspace-disasm-fast.py. The last changes objdump to
raw Thumb mode for quick string/branch inspection; its simple register tracking
still requires manual confirmation of every string reference.

Next: trace the stock framework's actual bridge configuration entry (including
the deprecated Configure path /0x23527ec and the feature-setting structure),
rather than assuming all consumers use BridgeConfigurator slot48. Resolve the
semantic source of feature6 and compare it with the separate AddToWorkspace33
setting. Missing creation tile root cause remains unresolved; no fix verified.

## ACTIVE PATCH CHECKPOINT — Nov 12, compaction handoff

Latest user goal: develop a patch enabling Workspace folder creation and adding /
moving books. User then requested compaction preparation/instructions. Continue
from here; do not restart the earlier broad investigation.

Authorization: local edits/builds and ANY emulator operations authorized. Real
Kindle stays READ-ONLY; ask explicit permission before any real-device write.
No real Kindle access or writes occurred in this patch-development continuation.
Do not run rejected workspace-context-live.py or export real-device heaps.

### Implemented locally, UNCOMMITTED / EXPERIMENTAL

Nested repo kppmods/extensions/home-quick-notes/native/gates.h:
- Image::string now accepts Thumb16 ldr r1 literal in addition to existing ldr.w.
- Added findWorkspace(Image), independently finding AddToWorkspace feature33.
- Validates name literal / add, preceding BL + CBNZ r0, feature ID instruction
  name+48 ==0x2321, enabled string at branch destination, target branch+24,
  backwards branch instruction0xe7f3. Patches only CBNZ to unconditional B.
- Cached5.20 executable finds0x257f41c (original0xb950 ->0xe00a).
  Existing11 /53 scanners still find0x257ec5c /0x257faca.

native/quick-notes.cpp:
- Adds third gate; all3 must be unique before any patch.
- Claims quicknotes.workspace-default hook; deduplicates executable pages using
  vector (3 gates may span more than2 pages).
- Startup log now says NotebookTabRearchitecture, UCM-QN and AddToWorkspace
  defaults enabled in KPP memory.
- No tile-byte override, policy122, model identity, registration or migration
  patch added. Whether33 also restores creation tile is UNVERIFIED.

Tests tools/check-home-quick-notes-native.cpp now covers all3 gates and <=6changed
bytes. Existing ambiguity/corrupt/already-patched rejection checks pass.
Do not confuse local scanner success with real feature/UI success.
Manifest still1.1.0 (NOT bumped yet), display rename from earlier remains local.
README currently only earlier rename edits; update with actual experiment result
before considering a release. No commit requested/performed.

### Verification already completed

WSL FedoraLinux-44:
cd /mnt/c/Users/<you>/Desktop/kindle-modding/kppmods
 g++ -std=c++17 -O2 tools/check-home-quick-notes-native.cpp -o /tmp/check-quick-notes
 /tmp/check-quick-notes /home/<you>/quick-notes-native
=> all3 unique and negative tests pass, <=6changed bytes.
Windows node kppmods/tools/check-home-quick-notes.cjs => compatibility/defaults/
lifecycle checks passed. Nested git diff --check passed.
Copied ONLY gates.h and quick-notes.cpp to ~/kppmods matching paths, then:
 cmake --build /home/<you>/kppmods/build/kindlehf --target kppmods-home-quick-notes -j2
=> succeeded using existing Bootlin toolchain. Output:
~/kppmods/build/kindlehf/native/modules/libkppmods-home-quick-notes.so
readelf -V => max GLIBC_2.4, GLIBCXX_3.4, CXXABI_1.3.9, safe ceiling.
No full packaging/build/install performed. Other WSL source may not contain
Windows rename; avoid wholesale sync without checking unrelated changes.

### Emulator modifications and current state — IMPORTANT

Existing scribe1-5201 was already running, no cold boot. SSH:
root@127.0.0.1:4022, key ~/eink-emulator/build/ssh/id_ed25519, scp -O.
Fake-registration ENABLED: payload disabled.json was ["koreader"].
Actual state path: /mnt/us/.eink-sdk/var/lib/kppmods/disabled.json
NOT /var/local/kppmods/disabled.json. Env /var/local/kindle-opkg/env was absent
before reactivation; /var/run/eink-sdk/usr/bin/kppmod works afterwards.

BEFORE copying new library backed up emulator extension + disabled selection to:
backups/emulator-workspace-before-20261112.tgz
Tar listing verified extension README/manifest/main.js/native library and
/mnt/us/.eink-sdk/var/lib/kppmods/disabled.json. This is extension/config backup,
not notebook data backup. No new notebook/folder content created so far.

Copied new library to emulator persistent payload:
/mnt/us/.eink-sdk/usr/lib/kppmods/extensions/home-quick-notes/lib/libkppmods-home-quick-notes.so
Then sh /mnt/us/.eink-sdk/control/activate && /var/run/eink-sdk/usr/bin/kppmods-start.
Activation/broker restart succeeded, but runtime reload eventually returned:
 kppmod: Could not reload runtime Upstart configuration
Old KPP PID18964 was still running with OLD two-gate log. Do not claim33loaded
from that status. Pending jobs kppmainapp,statusbar remained. No new runtime
was prepared; current still runtime.OyqwO7.

Emulator sleep screen showed birch trees. lipc-set-prop com.lab126.powerd wakeUp1
TIMED OUT (lipcErrTimedOut), so wake not confirmed. Not a patch regression proof.
QMP screenshot captured to local cache emu-workspace-33.{ppm,png}; it's just
screensaver, NOT Workspace. New screenshots must verify actual UI.

Recovery action executed (EMULATOR ONLY):
1 scp newlib to /tmp/workspace-quicknotes.so
2 timeout20 initctl stop kppmainapp
3 cp /tmp/workspace-quicknotes.so to
 /var/local/kppmods/current/lib/kppmods/extensions/home-quick-notes/lib/libkppmods-home-quick-notes.so
4 initctl start kppmainapp
ALL completed: last tool session59158 exited0 and returned
 kppmainapp start/running, process25395
This is the NEW process to watch. The last status capture was during its startup,
showed no kppmainapp native entry yet, operation_pendingfalse but pending_jobs
kppmainapp,statusbar. Need fresh status to confirm3-gate log/no native errors.
Do NOT redeploy blindly on stale/empty status. Stock process may take17+min TCG.

Existing emulator infrastructure from earlier test remains:
framework PID9298 (Java9443), messagebus19272, powerd19573, appmgrd19409.
/var/local/DISABLE_NATIVE_THREAD_FREEZE_DETECTION exists (correct marker).
XTest helper ALREADY on emulator: /tmp/quicknotes-x-tap X Y.
QMP touch had failed before; XTest is known working alternative. No need rebuild.
Avoid dumping full ps -ef Java command line; it is huge/noisy.

Screen capture:
 wsl -d FedoraLinux-44 -- python3 /home/<you>/eink-emulator/scripts/eink-qmp.py --machine scribe1-5201 screendump /tmp/workspace-33.ppm
 wsl ... cp /tmp/workspace-33.ppm /mnt/c/Users/<you>/Desktop/kindle-modding/kppmods/.cache/home-quick-notes/emu-workspace-33.ppm
 Windows Python PIL converts PPM to PNG; functions.view_image sees PNG.
Direct Windows reading \\wsl.localhost path was denied; copying via WSL works.
QMP helper documentation ~/eink-emulator/docs/qmp.md.

Private status captures:
kppmods/.cache/home-quick-notes/emu-status33.json (old18964),
emu-status33-latest.json (old18964), emu-status33-restart.json (startup noKPP).
Parse status JSON to print ONLY operation_pending,pending_jobs, native process/
pid/errors and home-quick-notes entries. Full status includes all config/scripts
and is needlessly long. User expects concise meaningful progress updates.

### Next actions after compaction

1 Fresh emulator status. Confirm NEW25395 (or its respawn) loaded log naming33,
   fake-registration active and zero nativeerrors. If fails, inspect targeted
   logs and revert emulator library from recorded backup if needed.
2 Wake emulator / inspect screen; use /tmp/quicknotes-x-tap if QMP touch stalls.
   Do NOT call real Kindle input. Navigate stock Workspace and inspect plus tile,
   creation menu Create folder and Add from library. Test folder creation locally
   if available; verify actual screen and record separately from sync credentials.
3 If33 restoresbooks but nottile, continue static bridge-settings trace. Do not
   ship unconditional sourcefeature6/contextbyte3 override without understanding
   broader sync effects. Flag122 remains unproven and selects weblab names.
4 Update README/version and knowledge with actual result. Do not claim cloud book
   sync/moving or real-device behavior from fake-registration emulator alone.
   Obtain device-write permission before deployment, with backup first.

New static helpers this turn: workspace-setting38.py (235range source+38 reads
only found setter, no established capability mapping); workspace-bridge-callers.py
(direct BL misses virtual/BLX); no breakthrough linking33tofeature6yet.

Keep unrelated root deletion D emu-home2.png untouched. Root notes from earlier
are uncommitted; nested display rename manifest/README also uncommitted. No new
branch or commit made. Latest user asked checkpoint, not pause/cancel of task.

## Emulator testing continuation — Nov 12

Fresh status confirms KPP PID25395 loaded the experimental three-gate library:
NotebookTabRearchitecture, UCM-QN and AddToWorkspace defaults enabled; fake
registration active; native errors0. Runtime path runtime.64xMyY. Statusbar still
reports older runtime.OyqwO7 and pending_jobs remains kppmainapp/statusbar, so
those fields alone are not completion evidence.
Guest log at17:30:54 confirms `AddToWorkspace has been initialized`.
Screenshot emu-workspace-33-now initially displayed Application Error. Dismissed
using emulator XTest and retried Home through appmgrd start URI. That request at
17:34 failed because KPP had not registered `load` yet; KPP was still initializing.
At17:38 it continued performing Ignite initialization/ordering operations. No
new deployment or restart was issued. Wait for load-handler readiness before
retrying Home. The correct native watchdog marker was already present.

Private logs: emu-start33.log, emu-launch33.log, emu-progress33.log; status
emu-status33-now.json. Emulator only: no real Kindle access. UI controls remain
unverified. README now explicitly labels the three-gate working tree experimental;
manifest remains1.1.0 pending actual feature validation.

At17:40..17:42 guest UTC, powerd reads/writes (preventScreenSaver, wakeUp,
state) each exceeded the12s diagnostic timeout. Wake/prevention is NOT confirmed;
do not assume temporary sleep prevention succeeded. No recovery/restart performed.
KPP continued native startup and notebook network-event handling at17:42, same
PID25395; application load handler still absent. Cloud auth unavailable errors
are expected with fake registration. No UI-feature success claimed.

## Emulator interaction result — Nov 12, three-gate patch

The new KPP PID25395 completed JavaScript startup at17:48:57..17:49:01 guest UTC.
`home-quick-notes: script evaluated` and javascript-ready event observed, and
`lipc-probe com.lab126.KPPMainApp` then listed load/go/pause. Earlier Application
Error was from opening before that readiness. No KPP restart/redeploy was needed.
Home visibly rendered the lined Quick Notes preview. Correct watchdog marker
remained in place; no watchdog code shipped. Temporarily reniced JSQueue TID26262
to -10 during initialization, restored it to0 before interactive checks. This
was emulator-only scheduling infrastructure, not part of the extension.

Verified using real stock UI / XTest on the emulator (fake-registration enabled):

1. Workplace tab opened with the plus creation tile and retained Quick Notes,
   Page2of2 from the earlier test.
2. Plus menu offered Create notebook, Create folder, Add book or document.
3. Create folder opened the stock naming dialog; accepted default Folder 1.
   Folder visibly appeared with No items.
4. Add book or document opened a real selection screen. Initially empty because
   this emulator had no library books. Created a synthetic nonprivate ASCII file
   locally, then scp'd it to emulator /mnt/us/documents/WorkspacePatchTest.txt.
5. Targeted `lipc-set-prop com.lab126.scanner reScanFile /mnt/us/documents/WorkspacePatchTest.txt`
   returned lipcErrInternal. Normal `lipc-set-prop com.lab126.scanner triggerUpdate 1`
   succeeded; Library showed WorkspacePatchTest with Downloaded filter.
6. Reopened Workspace plus > Add book or document. Test document listed. Selected
   its tile, Add enabled, clicked Add. Document visibly appeared in Workspace root.
7. Its ellipsis > Move/remove from Workspace opened stock Move item screen.
   Opened Folder 1, Move enabled, clicked Move. Root then showed Folder 1, 1 item,
   and the document no longer at root. Opened Folder 1: document visibly present.
8. Final status emu-status33-tested.json: same KPP PID25395 native errors0;
   statusbar PID31462 errors0. No real Kindle access or writes in this test.

This demonstrates local folder creation, library-document addition and folder
movement work with the experimental three-gate patch on Scribe1 fw5.20.1 with
fake registration. It does NOT establish cloud sync, Amazon-purchased book
eligibility, reboot persistence, or behavior on real fw5.20.0.1. Cloud auth / sync
warnings continue with fake registration. No extra tile-byte/configurator,
registration, model, policy122, migration or fastsync patch was required to obtain
these emulator UI results. We have not performed a two-gate A/B comparison on this
same emulator state, so do not claim the missing real-device tile's root cause
is conclusively isolated to33. Gate33 is a working candidate, not a deployed fix.

Private screenshots in kppmods/.cache/home-quick-notes/:
- emu-workspace33-tab.png (plus tile)
- emu-workspace33-menu.png (three actions)
- emu-workspace33-folder-created.png
- emu-workspace33-picker.png (initial empty picker)
- emu-workspace33-document-added.png
- emu-workspace33-moved-root.png
- emu-workspace33-folder-content.png (document inside Folder 1)
Keep screenshots, test doc, status JSON and raw logs out of Git.

Emulator left running in Folder 1 with the synthetic document retained for future
inspection. No extra notebook/page created. Existing Quick Notes retained.
Backup reference remains backups/emulator-workspace-before-20261112.tgz (extension
and disabled-selection only, NOT notebook/folder database rollback). Real device
still has earlier released two-gate1.1 deployment; this test does not alter it.

Current source README documents this result and limits. Manifest remains1.1.0;
working tree is unreleased/uncommitted. Next release preparation: bump version
and refresh packaged README/UI metadata with native artifact through normal build;
then ask explicit real-device write permission before backup/deploy/reload. Keep
fake-registration off on real device. Do not assume changing source version alone
updates emulator installed metadata; its test used replaced native library only.
No further broad static investigation is needed before reporting these results.

## Release preparation — Nov 12

User requested commit, then explicitly authorized Kindle deployment. Native patch,
scanner tests and display-name change committed in nested kppmods as ec9565c
(Enable Workspace folder and document actions on Scribe 1). Version bumped1.2.0;
README now documents observed emulator result and remaining validation limits.
Preparing backup/build/deploy/reload under that explicit authorization.

## Real Kindle deployment — Nov 12, authorized and completed

User requested "Commit. Then I authorise deployment to kindle." Code commit
 ec9565c (version1.2.0), investigation commit95c900f. Synced only the extension
source to WSL, rebuilt normal kindlehf targets and installed staging. Verified
packaged manifest1.2.0 with requested title, native maxGLIBC_2.4. No toolkit or
firmware binary changed. Deploy script used fixed SSH defaults and normal backup,
copy, link-manifest generation, scriptlet, activation and runtime reload flow.

Backups before install (validated tar listings):
- backups/kindle-workspace-data-20261112-185930.tgz: /mnt/us/system/ksdk and
  persistent kppmods settings. This is a metadata/state snapshot, NOT full legacy
  notebook-content backup. Streamed directly to PC; initially timestamp-less
  local name due shell quoting, then renamed locally to deployment timestamp.
- backups/kindle-backup-20261112-185930.tgz: normal SDK/payload backup, tar-exit0.
- Device rollback payload /mnt/us/.eink-sdk-backup-20261112-185930.

Reload succeeded; current runtime.SvzRrv, KPP PID7531, statusbar7487. Status:
1.2.0 active with all3 defaults named in startup log, UI script evaluated,
zero native errors, operation_pendingfalse and pending_jobs[]. Disabled selection
preserved, including fake-registration OFF. No emulator scheduling or watchdog
workaround deployed. No automatic real-device input or test content creation.

Read-only framebuffer stream (no device screenshot write) showed stock Workspace
with PLUS CREATION TILE VISIBLE, alongside existing notebook previews. Downloaded
and Notebooks filter chips were visible too; this is direct evidence that those
filter selections do not by themselves explain the earlier missing tile.
Private capture kppmods/.cache/home-quick-notes/kindle-workspace12.png.
On-device folder creation and book add/move interaction, cloud sync, reboot
persistence remain for user confirmation; emulator interactions already verified.

Deployment log private .cache/home-quick-notes/kindle-deploy12.log and compact
status source kindle-status12.json. User unrelated deletion emu-home2.png untouched.

## User confirmation — Nov 12

After deployment and the request to try Create folder and Add book or document,
the user reported: "It worked." Record the Workspace upgrade as user-confirmed
working on the physical Kindle, in addition to the emulator interaction checks
and read-only on-device plus-tile verification above. The report did not specify
individual operations, so do not claim separately verified cloud synchronization,
purchased-book eligibility or reboot persistence. No additional device access,
writes or configuration changes were needed to record this confirmation.
