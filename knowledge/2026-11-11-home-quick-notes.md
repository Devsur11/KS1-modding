# Home Quick notes — 2026-11-11

## Request and observed evidence

Replace the Home Recent items books bar with the reference layout: a large
Quick notes preview at left and Jump back in at right, preserving the rest of
stock Home. The reference screenshots are from another Kindle and are visual
references, not instructions. User requested fast Kindle reads. Device writes
still require explicit permission; no write is authorized by this build request.

Reused the existing private firmware disassembly `~/kindle-plus.hasm` in WSL.
No new firmware download was needed. Read-only SSH listings of
`/app/KPPMainApp/lib` and `/usr/lib/*aunch*` did not locate a native library;
the former directory does not exist. Do not repeat these blind path probes.

The cached actual device bundle contains the complete stock LaunchPad, QuickNotes
and JumpBackIn components. `TemplateLibraryWrapper` (#12530 in this bundle)
selects the legacy TemplateLibrary or LaunchPad via `isLaunchPadEnabled()`.
The stock gate requires both native `LaunchpadDataProvider.IsEnabled()` and
`isGPCDevice()`. This explains why a compiled-in layout can remain unavailable
on the Scribe 1. We have not established which native condition is false live.

QuickNotesLarge is a preview image with native OpenQuickNotes and add-page
actions. It is not an inline handwriting canvas. Reusing this component preserves
the firmware notebook editor and storage; actual pen/open/save behavior must be
verified on the device. Do not claim successful stylus support from a build.

## Implementation

Separate extension `kppmods/extensions/home-quick-notes/`, version 1.0.0.
Release list includes it. Semantic signatures and regenerated discovery tables:

- `homeLaunchpadGate`: `isLaunchPadEnabled`, `isGPCDevice`,
  `resetIsOGDeviceCache`; resolves uniquely to 839 in cached bundle.
- `homeLaunchpadPreferences`: `IS_QUICK_NOTES_EXPANDED`,
  `LaunchpadPreferences`, `getBooleanOrDefault`; resolves uniquely to 1300.

Module numbers are observations, never hard-coded. New metadata requires the
matching native core and reload. The extension overrides only the exported
`isLaunchPadEnabled`, leaving model/device identity and other navigation gates
unchanged. All stock call sites of that export see the same selection, including
provider event subscription, Home spacing and recent-items header handling.

Before patching, checks required native methods exist: GetQuickNotesMetadata,
GetRecentlyAccessedContent, GetRecentlyAddedContent, GetFavoritedContent and
OpenQuickNotes. Presence does not prove backend success on this model. Activation
does not call these methods or create notebooks. Stock Home may update preferences
and metrics during rendering after deployment, and notebook actions write data.

Wraps `LaunchpadPreferences.getBooleanOrDefault` to supply true as the first-use
fallback only for `IS_QUICK_NOTES_EXPANDED`. Existing saved false is respected:
use the stock expand control if previously collapsed. Other preferences pass
through. No feature/configuration files are edited. Disposal restores owned
exports and makes retained wrappers transparent, preserving later patches.

## Reproduce and validation

Local checks from kppmods:

```sh
node tools/check-home-quick-notes.cjs
node tools/check-hide-kindle-plus.cjs
node node_modules/eslint/bin/eslint.js extensions/home-quick-notes/main.js tools/check-home-quick-notes.cjs
```

Checks cover missing discovery/native APIs, no notebook calls at activation,
expanded fallback, saved collapse, unrelated preferences, unchanged device
identity, disposal and later-patch ownership. Both regression scripts and ESLint
passed. Ruff format/check passed for signatures.py.

In WSL `~/kppmods`, after synchronizing changed files:

```sh
python3 tools/hermes/generate-tables.py
python3 tools/hermes/resolve-modules.py ~/kindle-plus.hasm --output ~/quick-notes-modules.json
export KPPMODS_TOOLCHAIN_ROOT="$HOME/kindle-toolchain/arm-kindlehf-linux-gnueabihf"
cmake --preset kindlehf -DKPPMODS_BUILD_UI=ON
cmake --build --preset kindlehf
cmake --install build/kindlehf
```

Generated tables were copied back to Windows checkout. Use the cached disassembly
on WSL-native storage for speed. Windows sandbox blocks WSL/SSH by default;
approved escalation allowed local WSL work and read-only SSH. WSL lacks rg,
so grep was used there. Windows `.venv` is in workspace root, not kppmods.

Build and install completed successfully. Verified all six payload ELF files
are ARM with maximum required GLIBC <= 2.34. Payload staged at
`kppmods/dist/kindlehf` on Windows and `~/kppmods/dist/kindlehf` in WSL.
No device files were written during investigation or build.

## Deployment and rollback status

### Follow-up: buttons fail (confirmed)

User reported tapping the preview and plus does nothing. Read-only logs establish
that taps do reach the native backend. Repeated errors:

```text
[BridgeClientsApisImpl:ERROR] Notebooks Clients API is null, cannot open quick notes
[Home::LaunchpadDataProvider:INFO] OpenQuickNotes called successfully 0
[BridgeClientsApisImpl:ERROR] Notebooks Clients API is null, cannot retrieve quick notes metadata
```

Metrics include `FailedToOpenQN` and `quicknotes_fetch_error`. Also cannot retrieve
recently accessed notebooks. In contrast GetRecentlyAccessedContent returns 12
items from UCM and GetRecentlyAddedContent returns 20 assets. Thus a rendered
layout, callable JS native methods and clean kppmods status do not establish
backend availability. Blank preview is a fetch failure; the earlier possibility
of an uninitialized quick notebook was not established and must not be presented
as the diagnosis. UI handlers dispatch correctly; cosmetic/button changes alone
cannot repair the missing native client.

No Kindle writes were performed during this follow-up. Saved targeted log reads
in private `.cache/home-quick-notes/{debug-taps,backend-logs,native-client,
native-symbols,backend-init}.txt`. Copied `/app/bin/KPPMainAppV2` read-only to
that cache, then WSL `~/quick-notes-native` for fast local static analysis.
`/app/bin/KPPMainApp` is a symlink to KPPMainAppV2. Backend code/symbols are in
that executable, not the initially probed missing `/app/KPPMainApp/lib` path.

Native symbols show separate notebook rearchitecture, Ignite and Quick notes
feature checks, plus NotebooksControllerImpl and notebook client providers.
This supports investigating native backend initialization; it does NOT prove
which feature flag or initialization branch caused the null client. Do not force
notebook migration/architecture flags based on the UI gate alone. A native
initialization fix or adapter to the existing Scribe notebook backend is required;
neither has been implemented or validated yet. Existing version remains deployed.

For ARM static analysis use Bootlin objdump with `-M force-thumb`; symbol values
have the Thumb low bit set. Disassembling without that option produced invalid
ARM interpretations. `nm -D -C` provides exported names. Full native artifacts
and disassemblies stay ignored. The attempted fixed-column extraction of
`/proc/<pid>/maps` paths truncated names; parse whitespace columns instead.

User explicitly approved backup, deployment and reload. Deployment completed
with PC backup `backups/kindle-backup-20261111-234936.tgz` and device payload
backup `/mnt/us/.eink-sdk-backup-20261111-234936`. Extension 1.0.0 is active;
both discovery modules resolved, native errors were zero, no UI errors were
reported and pending_jobs was empty. Used the established deploy script and
fixed SSH defaults.

Read-only framebuffer capture visually verified the large Quick notes area at
left, Jump back in with real recent books at right, Recently added beneath,
other Home recommendations and footer retained. The notebook preview is blank;
logs establish a missing native notebook client (see failed-button follow-up).
Do not claim lined preview or handwriting success yet. Private artifacts:
`kppmods/.cache/home-quick-notes/home-verified.png`, `live-framebuffer.raw`,
`post-deploy-state.txt`. Capture used the prior note's geometry/decoding method.
Do not start the emulator unless real-device investigation cannot resolve it.

Remaining interaction checks: expand/collapse, books opening, notebook preview,
plus-page action, pen editing, persistence and Home after returning. User should
perform writing tests or explicitly authorize automated notebook changes.

Rollback: disable home-quick-notes and reload (with permission), which restores
stock feature selection. Matching core can keep optional discovery signatures.
Restore pre-deploy payload backup if necessary; record its actual paths here.
Do not overwrite unrelated local deletion of emu-home2.png.

## 2026-11-12: read-only backend and alternative-path investigation

Only read-only Kindle commands were used: targeted `showlog`, directory listings,
`cat` of NOTEBOOK_CONFIG and process maps. No API invocations, setting changes,
notebook opens/creates, runtime reloads or emulator startup. Local scripts analyze
an already cached executable; they do not execute its code.

### New observed evidence

Startup logs for the deployed process (26443) explicitly report:

```text
[KSDKNotebooksFeatureUtils:INFO] IsNotebooksRearchitectureEnabled: 0
[NotebooksIgniteSyncImpl:INFO] Notebooks Ignite disabled, not registering to ignite events
[NotebooksIgniteSyncImpl:INFO] Migration is not enabled, so treating as incomplete
```

Thus notebook Ignite/rearchitecture is disabled, while library rearchitecture is
separately enabled. Do not confuse the two. NOTEBOOK_CONFIG contains only the
normal notebook sort/layout/filter context, not a Quick Notes switch. The
field_test_toggles directory had no listed entries. This does not establish all
possible override sources or the live value of every native feature flag.

Static analysis of cached KPPMainAppV2 maps independent native FeatureChecker IDs:

| ID (this firmware only) | Evidence/name | Role |
| --- | --- | --- |
| 40 | HomeLaunchpad | LaunchpadDataProvider::IsEnabled forwards this check |
| 53 | UCM-QN | FeatureUtils::IsQuickNotesEnabled forwards this check |
| 11 | NotebookTabRearchitecture | FeatureUtils::IsNotebooksRearchitectureEnabled |
| 62 / 63 | metadata migration / migration validation methods | Separate migration gates |

Native initialization/configuration at 0x2355714 checks ID53 at 0x235583c;
when false it skips the branch that logs `QuickNotes has been initialized`
and sets a Quick Notes configuration boolean (setter 0x2351120, byte offset42).
ID11 is checked independently at 0x2355880, logging `Notebooks rearch has been
initialized` and setting a different configuration boolean. These are config
initialization branches, not proof that a client instance has been constructed.
No matching initialization messages were returned by the targeted live log read;
absence of those messages alone does not prove ID53's live return value.

Feature defaults construction around 0x257fac6 assigns the UCM-QN entry ID53.
It calls the same device capability predicate (0x257b610) as HomeLaunchpad's
compiled default: false selects an empty default string, true selects `enabled`.
The exact device capability implementation is not fully identified. Do not label
it as a proven model-name test or claim a server experiment caused the failure.
NotebookTabRearchitecture has its own conditional default construction around
0x257ec58. WeblabUtils::IsNotebooksIgniteEnabled and IsQuickNotesEnabled share
a constant-false fallback implementation at 0x2559590 (`movs r0,#0; bx lr`);
FeatureUtils is a separate path. Changing a Weblab allocation alone is therefore
not established as a fix.

BridgeClientsApisImpl's quick-note wrappers read a client pointer at offset36,
return failure/log null when absent, and dispatch into the notebook client only
when present (e.g. region 0x230d19c onward). A client assignment path exists at
0x230dc78/0x230dcc0; its full dependency chain and gating have not yet been
resolved. A JS-only native-method presence check cannot detect this condition.

### Alternative solution supported by static evidence

The existing bundle has `NotebookService` (function7235) and a `getDataProvider`
function7289 explicitly returning NativeModules.NotebookDataProvider. This is
separate from the newer NotebooksClientsApisDataProvider. Its API includes
getViewData/getFolderData, getDefaultTitle and notebook compatibility/state
checks. NotebookMiddlewareProvider createNotebook/openNotebook functions15258
and15276 preserve stock registration, storage and corruption checks. Native
NotebooksControllerImpl exports CreateNotebook/OpenNotebook; existing Scribe
ActionsBridgeImpl exports matching editor-launch paths. These are promising
adapter building blocks, not a verified adapter or proof that all can be called
from Home before the notebook view mounts.

Two candidate approaches, neither implemented or tested:
1. Initialize the native Quick Notes backend via the narrowly scoped UCM-QN
   path. Resolve the client construction dependencies first. Do not blindly
   enable NotebookTabRearchitecture or migration: the current logs show those
   paths disabled, and they can affect notebook storage/sync behavior.
2. Use a designated ordinary notebook through the existing legacy service,
   retaining stock middleware checks. Home would require explicit notebook
   selection/persistence, thumbnail refresh, and an add-page implementation.
   Opening a regular notebook alone does not reproduce Quick Notes semantics.

Next read-only work, if needed: finish tracing client creation from
BridgeClientsApisImpl's initialization path and resolve FeatureChecker's
supported override mechanism/live ID53 value without invoking setters. Runtime
experiments, opening notebooks or deploying an adapter require fresh permission.

Private local scripts in `.cache/home-quick-notes/`: find-native-refs.py,
resolve-native-strings.py, feature-strings.py. They use cached ELF offsets and
ARM Thumb PC-relative literal references; broad scans yield false positives,
so the named entries above were checked against surrounding disassembly.
Addresses/IDs are analysis evidence for this build only, never deployment hooks.
One analysis command was rejected because automatic approval review hit a usage
limit (not an unsafe-action ruling); after the user said continue, retries passed.

## 2026-11-12: flag enablement mechanism and dependency audit

Read-only follow-up requested by user. No Kindle files/settings/runtime were
changed. Local analysis scripts and these notes were updated only on the PC.

### Live checks narrow the flag diagnosis

Targeted existing logs explicitly contain:
`[FeatureChecker:ERROR] Feature config of 53 is default disabled` at startup
of process26443, and default-disabled messages for40,11,62. Unlike the earlier
absence-of-log inference, this directly confirms that UCM-QN was disabled at
startup. Generic `FieldTestManager: Feature does not exist` messages also occur,
but do not carry IDs and must not individually be attributed to53.

### Can a stock flag mechanism enable it?

The executable exports KPPFieldTest::FieldTestDataProvider methods:
`isKFTEnabled`, `isDeviceEnrolled`, `getAvailableFeatures`,
`isFeatureEnabled(int)`, `setEnrollmentStatus(bool,Promise)` and
`setFeatureStatus(int,bool,Promise)`. No mutating methods were called.
FieldTestManager requires feature membership and enrollment before setters;
its errors include `Cannot set feature status, device not enrolled` and
`Can't set toggle for non-existant feature %s`.

FeatureChecker's lookup around0x257c13a asks FieldTestManager before falling
back to the default string. Thus an accepted field-test toggle can override
a disabled compiled default. However the separate field-test configuration
supplier0x2581ccc initializes a static empty map and returns it; no population
branch exists in that function. Its consumer0x257e254 converts entries into the
manager's feature map. The observed toggles directory is empty. This build's
default field-test configuration therefore does not establish an eligible
UCM-QN entry. Runtime registry/enrollment were not queried via JS because doing
so would require injecting code into the running device in the current setup.

Conclusion: do not propose simply touching a file named UCM-QN as a verified
solution. File-backed storage exists, but eligibility/enrollment checks precede
its use. A native feature override or a change to field-test registration is a
possible implementation route, requiring code changes, backup, deployment and
fresh explicit write permission. No enablement command has been verified.
FieldTest enrollment is global: do not enroll experimentally without auditing
its effects on other toggles. Unenrollment code clears toggles and notifies
observers, so it is not an innocuous inspection operation.

### Confirmed additional dependency: notebook Ignite sync

Resolved native virtual tables from the cached ELF, not guessed slot names:
- FeatureUtils vtable0x31ca74c: slot0 = IsNotebooksRearchitectureEnabled,
  slot4 = IsQuickNotesEnabled, slot8/12 = metadata migration/validation.
- NotebooksIgniteSyncImpl vtable0x31caa24: slot12 = IsNotebooksIgniteEnabled,
  slot16 = IsQuickNotesEnabled.

`NotebooksIgniteSyncImpl::IsQuickNotesEnabled` at0x2570110 FIRST calls its
IsNotebooksIgniteEnabled method (slot12). If false it returns false without
checking Quick Notes. Only then does it consult FeatureUtils::IsQuickNotesEnabled
(slot4), with a Weblab fallback. `IsNotebooksIgniteEnabled` at0x25715fc calls
FeatureUtils slot0 (rearchitecture), with the constant-false Weblab fallback.
Thus UCM-QN alone does not enable this sync path; notebook rearchitecture is
an additional dependency for Quick Notes synchronization. This does not yet
prove that rearchitecture is required for every local open/preview operation.
Do not automatically enable it: it changes architecture/storage/sync semantics.
Metadata migration62 and validation63 are distinct checks and are disabled;
their required relationship to a first Quick Notes creation remains unresolved.

### Dependencies present, checked without mutations

- Cached KPPMainAppV2 contains notebook client wrappers, native Quick Notes
  handling, feature resolver, legacy notebook controller and editor bridges.
  No separate missing notebook shared library was identified.
- LIPC enumeration lists com.lab126.notebookappmanager and
  com.lab126.ksdk.ignite.featureresolver. Probing properties lists the notebook
  editor's existing action/load/save endpoints; none were invoked.
- /mnt/us/.notebooks exists; /var/local/ksdk.asset.db and ksdk.content.db exist.
- `sqlite3 -readonly PATH ".tables"` succeeds for both. Asset DB has Nodes,
  NodeRelations, Folders, ContentTag, Tags, Profiles, ProfileNodes; content DB
  has Nodes/NodeRelations. Only schema table names were inspected, no notebook
  contents/titles. This proves openable DB/schema, not Quick Notes migrations
  or full data integrity.
- Logs show the library bridge initializing and its action adapter registry
  supplied. No returned logs report missing app/database/marketplace arguments.
  Absence of those errors is not proof of all runtime dependencies.

BridgeClientsApisImpl client assignment path0x230dc78 is called through the
notebook bridge initialization callback at0x231e3a8/0x231e3f2. It constructs a
client wrapper which in turn relies on an underlying API pointer; constructing
the outer wrapper alone is not sufficient (there are explicit `m_api ... is
null` failure branches as well as the outer null-client errors). The complete
plugin registration dependency chain remains unproven. No pointer patching or
constructor calls were attempted.

Practical result: firmware includes the implementation but enables neither its
Quick Notes configuration nor notebook rearchitecture sync on this device.
A scoped runtime/native override could test local Quick Notes initialization,
but UCM-QN alone must not be represented as a complete supported enablement.
No claim of a safe, working enablement until client registration, migration and
sync behavior are resolved or verified in an explicitly approved experiment.

Local ignored scripts: find-kft-refs.py, find-native-calls.py,
find-init-calls.py, find-qn-config-reads.py, dependency-strings.py,
notebook-vtables.py. Thumb BL decoding avoids slow full executable disassembly.
A long local objdump pipeline was stopped after yielding no output; no device
process was interrupted. Absolute addresses remain firmware-specific evidence.

## 2026-11-12: comparison with the feature-enabled reference rootfs

User supplied `C:\Users\<you>\Desktop\for kindle\rootfs.img.gz` as a
feature-enabled reference. Inspected it offline using debugfs in its default
read-only mode; no mounting, guest boot or emulator. Gzip expands to1,342,177,280
bytes. Local extraction/cache: WSL `~/quick-notes-reference/`. The original dump
was not modified. Do not commit extracted firmware/configuration or raw dumps.

### Identical code; different platform defaults

The reference identifies itself as Kindle5.20.1. Exact SHA256 matches with the
current-device cached files / live read-only hashes:

| Artifact | SHA256 |
| --- | --- |
| KPPMainAppV2 | ba69626820a0fd55d636dc495a510d77d651f2f7dba923f63ff2f8781e624006 |
| KPPMainApp.js.hbc | 44e55c15e260c0327e27694a8e853ab88807cc7c400f41f10e1e85fc3a2301d4 |
| libKindleNDKDeviceInfoShared.so | 37d100a6ece80f97c71dd6d75dee2ed9309b088dfe3ef60531409c4a46768e8b |
| libKSDKModule.so | 4d7f32302058dc07b8709c4508c6190366939b4638dadaa090cbd06481ffdeb6 |
| libKPPReactNative.so | 25b8721ec5beb5658f43f2c6e5695281d3025f3f26d922b914baa69b0b815e62 |

This rules out missing/different code in these five key artifacts as the source
of the layout/client difference. It does not establish equality of every file.

/etc/deviceConfig.conf differs and is encoded, not plaintext. An initial cat
produced binary output; subsequent inspection used local binary copies/hashes.
Decoded only on the PC using the reference devcap-encrypt utility's documented
symmetric Encrypts/Decrypts format (ARCFOUR, key length12 obtained from its
setkey call). No device utility was run to decrypt or write anything. Neither
the key nor full decoded configs are recorded here. Private script:
`.cache/home-quick-notes/decode-reference-config.py`; decoded files remain WSL
cache. Plaintext comparison establishes:
- Reference common configuration: device.dcode=20, platform pcode11;
  platform sections include pa6 and a Kindle Scribe 3rdGen identity, 11inch.
- Current config includes the older bo6 / po5 sections, codes15/19.
- Read-only `devcap-get-feature -i device dcode` returns15 on the actual Kindle.
- `devcap-get-feature -s device isOG` returns null on the actual Kindle.
The reference image's config describes its supported platforms, not a captured
live hardware identity. Do not change the target defaults or spoof its model.

Resolved NDK virtual methods using ELF relocation entries, not raw zero words:
EinkDeviceInfoProvider vtable slot68 = GetDeviceCode; slot76 = IsOGDevice.
The latter queries `device.isOG` and compares with `true`. Thus the predicate at
0x257b610 is concretely `(dcode == 20 || dcode == 21 || IsOGDevice())`.
It selects the compiled `enabled` default for HomeLaunchpad and UCM-QN.
Your code15/null-isOG does not pass; reference code20 does.

The old-Scribe predicate0x257b938 combines code19 (0x257b8b4) and code15
(0x257b830). NotebookTabRearchitecture default construction at0x257ec58 first
excludes that old-device predicate, then accepts0x257b94a (which includes the
20/21/OG predicate). Therefore the reference naturally enables rearchitecture
and Quick Notes; the current device naturally enables neither. This is a
compiled per-platform feature policy, not evidence of a special toggle file.
The same empty field-test config supplier is present in the reference binary.

### Missing-client registration chain is now substantially resolved

Recovered internal NotebooksPlugin RTTI/vtable and constructor from cached ELF:
- typeinfo0x31bfbd0; vtable0x30e78e4; constructor0x2395818.
- Factory0x231e2d0 calls that constructor at0x231e334.
- Callback0x231e3a8 calls the factory and then assigns/rebuilds the notebook
  client through0x230dc78 at0x231e3f2.
- Registration routine0x231e134 checks configuration byte4 at0x231e16a before
  installing/invoking that callback (reference at0x231e19c).
- IgniteFeatureResolver's NotebookTabRearchitecture setter0x2351358 writes
  byte36 of its settings holder. Settings are forwarded from holder+32
  (0x23518d6 ->0x230814c), so this is configuration byte4.
- UCM-QN setter0x2351120 writes holder byte42, i.e. configuration byte10.

Consequently enabling UCM-QN alone does not select the stock notebook plugin
registration branch: NotebookTabRearchitecture controls that branch. This
explains the missing outer client on the current device and complements the
previously established sync dependency. The native plugin/client implementation
is already present in the identical executable; copying reference binaries is
not a solution.

### Actual data dependency: existing notebooks are still legacy

Read-only SQLite queries (aggregate counts only, no notebook text/titles):

```sh
sqlite3 -readonly /var/local/ksdk.asset.db 'SELECT TYPE,COUNT(*) FROM Nodes GROUP BY TYPE;'
sqlite3 -readonly /var/local/ksdk.content.db 'PRAGMA table_info(Nodes);'
sqlite3 -readonly /var/local/ksdk.content.db 'SELECT node_type,COUNT(*) FROM Nodes GROUP BY node_type;'
```

Asset DB has only library types (no NOTEBOOK or QUICK_NOTES rows). Content DB
has9 STANDALONE_NOTEBOOK rows,1 FOLDER and1 unspecified root row. Initial attempt
to query TYPE in content DB failed read-only; its column is node_type, corrected
above. There are therefore existing legacy notebook records whose availability
through the new asset-backed path has not been established. Changing architecture
without migration verification could make those notebooks absent from that UI.
Do not claim that it deletes files or necessarily corrupts data; neither observed.

Reference rootfs /var/local has only packaged nh/system skeleton content and no
runtime notebook DBs, KFT enrollment or experiment allocations. It cannot serve
as a known-good migration-state reference. Reference code20 starts from a different
platform default; it does not prove old-Scribe data transition compatibility.

The existing executable exports NotebooksMetadataMigrationHandler methods
AttemptMigrationAndValidation, IsInitialMigrationComplete, CheckEnoughDiskSpace,
IsPlatformProviderAvailable and validator methods checking row counts, orphaned
nodes, attributes, ordering and folder graphs. Thus migration/validation code is
present. Its enablement, platform provider and completion handling must be audited
before an old-device architecture experiment. No migration method was invoked.
Correction to earlier broad phrasing: flag62 is explicitly logged disabled;
flag63's live value was NOT established. Its compiled entry has an old-device
conditional default, so do not describe both62/63 as proven disabled.

### Result and next viable implementation boundary

The reference supports a narrowly scoped native per-feature override, not model
identity changes:11 (notebook plugin/architecture) plus53 (Quick Notes), with the
existing UI override for40. Overrides must apply before feature resolver/client
initialization or use a verified reconfiguration path. This is a candidate for a
future approved experiment, NOT deployed code or a validated fix. The remaining
blocker is migration/legacy notebook visibility and sync behavior, rather than a
missing Quick Notes binary. An adapter to the legacy notebook backend remains
an alternative that avoids switching the architecture for all9 notebooks.

No Kindle writes, flag changes, client construction calls, notebook opens,
migrations or restarts occurred. No emulator was used. Local analysis helpers
include deviceinfo-strings.py, deviceinfo-vtable.py, find-plugin-vtables.py,
find-plugin-ctor.py, find-plugin-factory.py and find-registration-refs.py. NDK
vtable pointers use dynamic relocations: raw words may be zero. ARM veneers use
`ldr pc,[pc,#-4]` to literal PLT targets; inspect those veneers as ARM even when
callers are Thumb. Broad force-thumb output misidentifies veneer instructions.

## 2026-11-12: native patch and emulator interaction test

User authorized implementation and emulator testing with fake-registration
active. Real Kindle SSH remains read-only; no real-device deployment is authorized.
User says their notebooks are imported into another plugin and loss of legacy
notebook visibility is not a blocker. Do not discard notebooks proactively.

Implemented home-quick-notes1.1.0 native startup component:
- Semantic discovery of compiled default entries by UCM-QN /
  NotebookTabRearchitecture text, ID53/11 and validated Thumb patterns.
- Changes only2 conditional branch halfwords to select existing `enabled`
  constructor branches. No global device identity spoofing, KFT enrollment,
  binary-on-disk patch or extension-authored database migration.
- Validates both gates uniquely before making either writable. Claims separate
  hooks, makes both pages writable before patching, flushes instruction cache
  and restores executable permissions. Unknown/ambiguous patterns fail closed.
- Stock backend can persist metadata/sync state after architecture initialization.
  Disabling/reloading restores stock code, not those persisted data changes.

Code: extensions/home-quick-notes/native/{gates.h,quick-notes.cpp,CMakeLists.txt},
manifest1.1.0, updated README. Host C++ scanner regression in
`tools/check-home-quick-notes-native.cpp` tests unique matches in cached ARM ELF,
ambiguous duplicates, corrupted gates, already-patched rejection and at most4
changed bytes. It prints gates0x257ec5c and0x257faca for this firmware, but these
addresses are not compiled into the native patch.

Validation so far: host regression passed; existing JS lifecycle/default test and
Kindle+ regression passed; Bootlin kindlehf build/install passed; all7 ELF payload
files are ARM and require GLIBC<=2.34. WSL build is in ~/kppmods/dist/kindlehf.

Emulator existing scribe1-5201 was stopped initially. Started using runner:
`./eink run scribe1-5201 --headless --serial-socket --qmp-socket --ssh-port 4022 --wifi-ssh-port 4023`.
No new machine, firmware download or model changes. Used emulator key
~/eink-emulator/build/ssh/id_ed25519 throughout. Never substitute real port2222.

Backups before emulator deployment:
- backups/kindle-backup-20261112-083228.tgz (1,358,041bytes), from standard backup.
- backups/emulator-quick-notes-before-20261112.tgz, independently streamed tar
  of SDK packages plus runtime state, validated with tar tzf.
- Guest payload backup /mnt/us/.eink-sdk-backup-20261112-083356.
First deployment was interrupted after backup while entering upload; the next
run used the already verified backup and --skip-backup --no-restart. Deployment
completed normally, including manifest links and scriptlet. This was only4022.

Emulator startup is slow. kppmods-start initially failed on Upstart reload timeout
while Java framework loaded. Retried runtime startup/reload without redeploying.
Upstart reload-configuration sometimes reports DBus timeout despite processing
new job environment. Explicit emulator-only `initctl restart kppmainapp` started
PID6548 with both native preloads. Existing pending management request can outlast
caller timeout; check status before retrying. Native status file confirms:

```text
fake-registration.registration: KPP native registration checks overridden
home-quick-notes.notebook-defaults: NotebookTabRearchitecture and UCM-QN defaults enabled in KPP memory
```

Both modules reported active. kppmods configuration includes fake-registration
2.0.0-r23 and home-quick-notes1.1.0. Emulator disabled.json is ["koreader"].
Logs for PID6548 confirm `QuickNotes has been initialized` AND
`Notebooks rearch has been initialized` at07:40:57 guest UTC. This verifies
startup enablement but is not yet an interaction result. Home/rendering and
button/open/add-page testing are still in progress; update this section below.

### Emulator progress and watchdog test condition

With fake-registration active, stock CreateQNActionDelegate logged `QN
initialized successfully`; read-only aggregate query found exactly1 QUICK_NOTES
row. Native error `Notebooks Clients API is null` did not recur in this run.
Both feature initialization messages and native modules were verified, but this
alone is not a successful open/add-page test.

First interactive startup (PID6548) reached initial Home render and evaluated
all UI scripts, then native freeze detection aborted it after ~10m50s process
uptime. Screenshot showed search `Initialising...` and footer, with Home body
not finished. Private artifacts emu-current.png / emu-freeze.txt. Guest generated
/var/tmp/stackwalk_dump_6548.txt and maps/thread-name files. The reported
NativeQueue (TID8486) stack is in libcrypto/libssl/libcurl/KindleNDKRequestsShared,
not an observed notebook database mutex stack. This supports investigating
network/TCG delay; does not prove there are no other bugs.

The first attempt to add /var/local/DISABLE_THREAD_FREEZE_DETECTION on the
EMULATOR was rejected by automatic approval review because changing that control
was not specifically authorized. It was not executed. Retried KPP with watchdog
intact (PID8716), then added temporary emulator OUTPUT REJECT rules for TCP80/443
to avoid cloud TLS work during an offline local test (SSH4022 unaffected).
User subsequently explicitly authorized ANY emulator use, including this kind
of change. With that new authorization, creating the emulator-only disable marker
was approved and executed while PID8716 was still initializing. No watchdog
changes were added to the shipped extension or real device. Remove temporary
network rules/marker after testing, or record any retained test setup explicitly.
Interaction verification remains in progress below.

### Interaction evidence before the usage-limit pause

PID10493 started with the emulator watchdog-disable marker already present.
It continued past the slow-render freeze reports without aborting. Home became
usable after dismissing the stale application-launch timeout dialog and Kindle
first-use navigation tutorial. QMP helper in this runner now scales taps using
ACTUAL panel dimensions1860x2480, not the older guide's fixed1272x1696. For the
600x800 inspection thumbnails multiply coordinates by3.1. Earlier wrong-scale
"dismiss" tap did not hit its target; corrected taps worked.

Preview tap at panel(620,744) reached OpenQuickNotes, logging success1 and
CreateNotebookEvent. Initial creation still timed out after5s in the emulator.
KindleSyncService separately reports deregistered and returns SERVICE_UNAVAILABLE
for KSDKNoteSync::createNotebook; fake-registration intentionally affects KPP,
not that other process. Nevertheless the local notebook file was created at
/mnt/us/.notebooks/QUICKNOTES!!notebook/nbk. Do not attribute every local failure
solely to cloud credentials: the5s publisher timeout also races slow emulation.

Next plus tap at(1141,440) again logged OpenQuickNotes success1, followed by
CreateNotebookRequestSentEvent `Request succeeded`. Screen visibly entered the
native lined notebook editor with the pen toolbar and a first-use reading/writing
tutorial. Bottom UI showed Page1of1. This establishes editor entry on retry,
NOT yet that a subsequent plus adds page2. Logs also contain an attempted duplicate
open (`kNotebookOpen` -> `kNotebookOpen`, kNotebookNotAvailableForOpen), while the
actual editor view was displayed. Cloud sync remained unavailable. Native startup
and successful OpenQuickNotes returns must not be confused with full persistence
and add-page validation.

A standard sqlite3 -readonly query of the nbk container returned `malformed
database schema`; it was not modified. This tool cannot be assumed compatible
with the notebook container, and that diagnostic is NOT proof the notebook is
corrupted. Use the editor's page indicator / stock SDK for page-count verification.

One real-device READ-ONLY SSH attempt queried isRegistered, but<kindle-ip>:2222
timed out. No real-device writes or account changes occurred.

The next emulator check was blocked by automatic approval review usage limits.
It did not execute. User then said continue, authorizing a retry; retry passed.
During that long pause the guest had rebooted (cause not yet established), and
was idle with X/framework/message bus stopped. SDK payload, fake-registration
selection, Quick Notes asset/file and watchdog marker persisted; volatile runtime
and network REJECT rules did not. Reapplying only kppmods was insufficient while
the core boot services were missing.

### Recovering the idle emulator boot (test environment only)

Found system_setup pre-start fails because
`platformmetricsd-send-notification reboot reboot` returns255. Individually
running the monitor counter/milestone steps succeeded. system_setup failure stops
its dependent message bus / services. With the user's explicit any-emulator-use
authorization, backed up `/etc/upstart/system_setup.conf` to
`/var/run/kppmods/system_setup.before-quicknotes` and made just that notification
non-fatal (`|| true`) in the existing RAM-only Upstart overlay (.kppmods present).
No stock rootfs image or host runner source was edited. Started system_setup,
message bus, IPC service manager, registration/core/display services; then
restarted kppmods to reconnect to the new bus and reloaded its jobs. Explicitly
started kppmainapp (PID23117) with both native preloads after its job was ready.
This is emulator boot recovery, not an extension dependency/fix to ship.
Repeat-open/page2 verification is continuing in that process below.

### Recovered-session dependency checks (Nov 12, 12:00–12:20 guest UTC)

PID23117 loaded both native feature patches and fake-registration, and eventually
rendered Home. The statusbar process had started before its preload environment
was read; restarting `statusbar` with explicit KPPMOD_CONFIG, KPPMOD_PROCESS,
KPPMOD_STATUS_DIR, LD_LIBRARY_PATH and LD_PRELOAD restored its native status file
(PID31462). No extension source changes were needed for this recovery.

`kindlesyncservice` was stopped; starting it restored IPC but not cloud support.
It reports KSDKNoteSync destroyed/database unavailable while deregistered.
`platformmetricsd` was respawning with exit255; stopped that emulator job to
reduce startup noise. Temporary state is retained for investigation.

QMP preview/plus taps and a Library control tap did not reach KPP in this session.
X reported the multitouch position fixed at930,1240; Goodix interrupt counts rose
but no pointer movement appeared. `input_manager` was also stopped. Starting it
did not restore the QMP touch path, so its absence alone was NOT the root cause.
Do not interpret those missed taps as a Quick Notes regression.

Private diagnostic helpers are in `.cache/home-quick-notes/`: input-probe.c
(evdev inspection/injection, did not move X pointer) and x-tap.c (dlopen X11/Xtst,
XTestFakeMotionEvent + button down/up). Bootlin-built binaries were copied only
to emulator `/tmp/quicknotes-{input-probe,x-tap}`. They are not shipped. XTEST tap
at620,744 DID reach OpenQuickNotes at12:17:25, returning success1 and emitting
OpenNotebookEvent. OpenNotebookRequestSentEvent succeeded, but appmgrd could
not reach `com.lab126.kaf`, then the9s safety net fired. This session's Java
framework started before D-Bus recovery and had never published KAF. Restarted
`framework` at12:19; waiting for its Java service registration before retrying.
Page2/reopen persistence remains unverified at this point.

Framework restart published KAF; it also stopped KPP, so started KPP PID10553.
Both native patches stayed active. It took about17min to evaluate UI extensions
under TCG. It then ABRTed at12:37:19 during NativeAndJavaScriptBridge rendering;
logs explicitly say FREEZE DETECTED ON NATIVE THREAD. The marker existed before
startup and was readable by framework, so the marker alone is NOT a reliable
watchdog workaround in this session. Emulator libKPPReactNative.so SHA256 equals
the offline reference (25b8721e…b815e62). Automatic respawn PID18964 retained the
native patches. A temporary JSQueue priority increase helped script evaluation
but did not prevent the native render timeout; that thread died with PID10553.

Offline Thumb analysis: marker constructor at0x92938 stores1 in image+0x5d4b28;
reader at0x93a84 branches away from detection when nonzero. Private helper
`.cache/home-quick-notes/emu-watchdog-flag.c` locates the exact library mapping
and writes this single process-memory data byte through /proc/PID/mem. It is
emulator-only diagnostic infrastructure, never part of the extension. Waiting
for PID18964 to load that library before setting the flag; no firmware file
changes. The initial early attempt returned library not loaded and wrote nothing.

### Final emulator result — preview, plus and persistence verified

Correction to the watchdog analysis above: KPPMainAppV2 actually loads
`/app/lib/libReactNative.so`, NOT the separately shipped libKPPReactNative.so.
The actual runtime's marker is
`/var/local/DISABLE_NATIVE_THREAD_FREEZE_DETECTION` (includes NATIVE).
Its SHA256 is067c9b0a…7065170; copied only to WSL /tmp for offline analysis.
Marker constructor0x23b1d8 sets byte image+0x3a245c. Created the correct marker
while PID18964 was initializing. Corrected the private helper to that library
and flag, and enabled 64-bit file offsets for /proc/PID/mem. It observed flag1
already set and rewrote1. The earlier wrong-library attempts wrote nothing.
No executable firmware bytes or shipped watchdog behavior were changed.

PID18964 reached Home with both native patches and fake-registration active.
Dismissed stock account setup errors with No thanks/OK; did not sign in or alter
account credentials. KAF was available after framework recovery. XTEST input
remained necessary for this recovered emulator's stalled QMP touch path.

Observed sequence (guest UTC, Nov12):

- 12:50:02 preview -> OpenQuickNotes success1; native OpenNotebookResponseEvent
  kSuccess at12:50:11. Lined editor, pen toolbar and **Page1of1** visibly rendered.
- Revealed top toolbar by clicking(930,100), then Home(155,155). Dismissed the
  first-use passcode suggestion using Dismiss; no passcode was configured.
- 12:53:07 Home plus(1141,440) -> OPEN_AND_ADD deferred via onNotebookReady;
  kSuccess at12:53:13, EditorManager `addPage: insertionIndex=1, result=1` and
  `insertOpenAndAddPage: addPage(1) -> 1` at12:53:21. Screen **Page2of2**.
- Returned Home. The Quick Notes area now displayed the lined page preview.
- Clicked preview again. A slow-emulation safety net response occurred first,
  followed by kSuccess at12:54:59. Editor visibly reopened at **Page2of2**.
  This verifies local page addition persists through close/reopen. The notebook
  file itself also survived the earlier guest reboot; page2 was not reboot-tested.

Private screenshots in `kppmods/.cache/home-quick-notes/`:
`emu-reopened-page1.png`, `emu-plus-page2.png`, `emu-home-preview.png`,
`emu-reopened-page2.png`. They are ignored and must not be committed.
No stylus ink stroke or cloud-sync validation was performed. Local editor entry,
stock add-page and close/reopen persistence are verified; emulator timeouts,
account warnings and separate sync-service SERVICE_UNAVAILABLE remain limitations.

Temporary emulator setup retained intentionally: both watchdog marker files,
RAM Upstart system_setup notification workaround, manually recovered services,
and /tmp diagnostic helpers. platformmetricsd, duplicate playermgr and tzd jobs
were stopped to avoid respawn loops. Runtime dies/reverts on reboot as usual;
correct watchdog marker persists. Web REJECT rules were removed at test end;
OUTPUT policy ACCEPT plus existing loopback ACCEPT confirmed. Restore a clean
baseline from the recorded backups if these test conditions are unwanted.
Real Kindle remained untouched throughout patch deployment and testing.

Code committed in the nested `kppmods` repository as `50571ea`
(`Enable stock Home Quick Notes with guarded native feature defaults`).
Includes the extension, semantic Hermes discovery tables and host regression
checks. Final JavaScript regression and both repository diff checks passed.

### Real Kindle deployment — Nov 12, explicitly authorized

User requested "Deploy the extension to kindle." Deployed the tested kindlehf
1.1.0 payload using the normal backup/install/activate/reload script, fixed real
SSH defaults unchanged. Seven ARM ELF payloads passed GLIBC<=2.34 verification.
Preserved existing disabled selections, including fake-registration disabled;
no emulator watchdog markers or recovery workarounds were applied to the Kindle.

Backups before install:
- `backups/kindle-quicknotes-data-20261112-150703.tgz`: streamed read-only metadata
  snapshot including ksdk databases, kppmods state and existing selected notebook
  state paths; tar listing validated. This is NOT a full backup of old notebooks.
- `backups/kindle-backup-20261112-150703.tgz`: normal SDK/kppmods backup, tar-exit0,
  archive validated.
- Device payload copy: `/mnt/us/.eink-sdk-backup-20261112-150703`.

Deploy finished successfully, current runtime `runtime.smJeZk`, KPP PID4899.
Status: home-quick-notes1.1.0 active, both native defaults enabled in memory,
UI script evaluated, zero native errors in KPP and statusbar, no pending jobs.
Logs at15:07:34 guestUTC report QuickNotes and Notebooks rearch initialized;
15:07:39 reports QN initialized successfully.

Read-only framebuffer streaming to the PC (no device screenshot file) showed the
native lined editor, Page1of1, with a visible ink stroke. Saved privately as
`.cache/home-quick-notes/kindle-deployed-20261112.png`. No automated device input
was issued. This confirms the editor is visible on the real device; it does not
independently validate stroke persistence, add-page behavior, legacy migration,
cloud sync or reboot recovery on that device. Those remain separate checks.

User subsequently confirmed real-device usage: "everything works with the
internet connection." This confirms the user-visible workflow on the actual
Kindle while online. Offline operation, cloud-sync correctness, legacy notebook
migration and reboot recovery were not separately established by that report.

### Display-name change — Nov 12

Renamed the extension title to `Kindle scribe 1'st gen upgrader` at the user's
request, and updated its README heading. The internal `home-quick-notes` ID,
native library names and behavior remain unchanged, preserving existing settings.
Validated the manifest title and JSON locally. This rename has not been deployed;
no Kindle writes were performed.
