# Kindle Scribe notebook storage: legacy vs the new asset DB

Investigated 2026-12-07 on the real Kindle Scribe 1 (firmware 5.20.3,
`/etc/prettyversion.txt`) over **read-only** SSH. The old system is documented by
`C:\Users\<you>\Desktop\notebook.koplugin\scribe-studio`; the new one was
unknown. This note records both, the file-format question, the DB change, and
what survives a migration in each direction.

Result in one line: **the notebook file did not change** — still one
`nbk` (KDF = SQLite + Ion, fingerprint-wrapped) per notebook in
`/mnt/us/.notebooks/<id>/`. **The catalog changed**: notebooks used to be
registered only in `/var/local/ksdk.content.db`; the new UI also registers them
in `/var/local/ksdk.asset.db` (schema `user_version` 45), which supersedes both
`ksdk.content.db` and the library DB `cc.db` for notebooks.

## 1. Device state that made the comparison possible

This device is a live mixed case, exactly as needed:

| Store | Notebook rows | Folder rows |
| --- | --- | --- |
| `/var/local/ksdk.content.db` (`Nodes.node_type`) | 12 × `STANDALONE_NOTEBOOK` | 1 × `FOLDER` (`<user-folder>`, 7 children) |
| `/var/local/ksdk.asset.db` (`Nodes.TYPE`) | 3 × `NOTEBOOK` + 1 × `QUICK_NOTES` | 1 × `<user-folder> (1)` (0 children) + root |
| `/var/local/cc.db` (`Entries`) | **0** | n/a |

The 12 legacy notebooks were created 2026-09-15 … 2026-10-13; the three
`NOTEBOOK` rows in `ksdk.asset.db` were created 2026-12-03 … 2026-12-07, i.e.
after the 5.20.3 image was installed (`/app/bin/KPPMainAppV2` dated Nov 27,
`/app/version_*` written Nov 27 15:58). Quick notes exist only in
`ksdk.asset.db` (`QUICK_NOTES`, created 2026-11-12).

```
title                    uuid      created          pages  in asset.db?
Matematyka algebra       ee92249a  2026-09-15 17:06 31     no
Matma geometria          7821f5b7  2026-09-15 17:07 43     no
Polski                   b2cffc76  2026-09-15 17:07 5      no
Angielski                28668d5c  2026-09-15 17:08 6      no
Fizyka                   978d8632  2026-09-15 17:08 7      no
Notatki                  9527aecb  2026-09-15 19:29 11     no
Niemiecki                3f4a4df4  2026-09-16 10:41 3      no
The Oliver files         d4be623c  2026-09-29 06:44 4      no
fizyka dodatkowa         e7d36cfa  2026-10-13 05:14 2      no
studio export test       3644a77c  2026-12-03 07:15 1      yes
Notebook 2               d64abbeb  2026-12-07 09:12 2      yes
Notebook 1               c9da283b  2026-12-07 14:11 1      yes
```

## 2. Where notebook files live (unchanged)

```
/mnt/us/.notebooks/
  <uuid>/                      standalone notebook        (12 legacy + 3 new)
  <hash>!!PDOC!!notebook/      notebook attached to a personal document (PDF)
  <asin>!!EBOK!!notebook/      notebook/annotation layer for a store book
  QUICKNOTES!!notebook/        quick notes
  clipboard/                   copy/paste scratch (empty at capture)
  thumbnails/<id>.png          cover images (212 KB total)
  page_cache/<md5>             rendered page cache, binary (2.2 MB total)
  .backups/                    empty at capture
  .tmp/scribe-ai/              empty scratch for AI jobs
```

Every notebook directory holds exactly:

- `nbk` — the notebook content (KDF).
- `nbk-journal` — SQLite rollback journal, 0 bytes when closed.
- `actions.log` — plain-text action journal, e.g.
  `ActionTableSaveStatus:started` / `ActionTableSaveStatus:success` /
  `SyncTableSaveStatus:success`; entries for deletes are base64 action records
  (the plugin's `scripts` decode them to filter ghosts).

No notebook lives in `/mnt/us/documents/` any more, and there is no `.nbk`
**document folder** on this device: `find /mnt/us -maxdepth 3 -name '*.nbk'`
returns nothing. Folder placement is metadata only — the filesystem is flat.

## 3. Did the notebook file format change? No

Sampled notebooks: 2 legacy standalone, 1 legacy book-annotation, 1 legacy quick
notes, 2 new (Dec 3 and Dec 7). All decode identically.

Container (byte level): SQLite 3 file, preceded by a 1024-byte header and
interrupted by a 1024-byte fingerprint record (`fa 50 0a 5f`) every 1 MiB.
`nbk` size = `1024 + n*1024 + pages*4096`; the smallest notebook is 37888 B =
9 pages + one fingerprint block. Checked across **all 65** `nbk` files on the
device — every one has `fa 50 0a 5f` at offset 1024:

```
06034714...!!PDOC!!notebook/nbk:37888   : fa 50 0a 5f
...
7821f5b7-.../nbk:9393152                : fa 50 0a 5f
...
ee92249a-.../nbk:10393600               : fa 50 0a 5f
```

Schema inside the unwrapped SQLite (identical for legacy and new):

```
tables: capabilities, fragment_properties, fragments,
        local_action_fragments, local_delta_fragments
capabilities: db.delta_update = 1, db.schema = 1
fragments payload_type = 'blob' (Ion binary); $ion_symbol_table holds 883 symbols
```

Decoded with kfxlib (`~/scribe-studio/vendor/scribe-library`, used by the
plugin's converter), legacy vs new:

```
legacy-quicknotes  tables=[...] caps={'db.delta_update': 1, 'db.schema': 1} symtab=883 pages=3 dims={(15624, 20832)} strokes=17
legacy-pdoc        tables=[...] caps={'db.delta_update': 1, 'db.schema': 1} symtab=883 pages=2 dims={(15624, 20832)} strokes=0
legacy-standalone  tables=[...] caps={'db.delta_update': 1, 'db.schema': 1} symtab=883 pages=6 dims={(15624, 20832)} strokes=1001
new-dec3           tables=[...] caps={'db.delta_update': 1, 'db.schema': 1} symtab=883 pages=1 dims={(15624, 20832)} strokes=46
new-dec7           tables=[...] caps={'db.delta_update': 1, 'db.schema': 1} symtab=883 pages=1 dims={(15624, 20832)} strokes=0
```

Page counts agree with the catalog (`Angielski` 6, `Notebook 1` 1). Same symbol
table size, same `nmdl.*` vocabulary, same page graph
(`document_data`/`metadata` → `$169`/`$170` page order, `nmdl.stroke_group`,
chunked stroke stories), same canvas 15624×20832 (= 1860×2480 at 8.4 px/mm),
same stock templates under `/app/standalonenotebook/templates/<kind>/book.kdf`.

**So the per-notebook content format is unchanged between the two systems.**
What a converter/writer needs is untouched: this is the "legacy KDF/SQLite"
format the plugin already reads and (after a native open/save test) writes.

## 4. Where the metadata is stored, old vs new

Notebook metadata was never in `cc.db`: none of the 12 notebook UUIDs appear in
`Entries`, and no `p_location` contains `.notebooks` (84 entries have a location;
0 point at notebooks). `cc.db` is the library/book catalog only.

### Old: `/var/local/ksdk.content.db` (65536 B, `user_version` 0)

```sql
CREATE TABLE Nodes (
  uuid TEXT PRIMARY KEY, title_collation TEXT COLLATE icu, author_collation TEXT COLLATE icu,
  node_type TEXT, download_state INTEGER, search_metadata TEXT,
  last_access_time INTEGER, last_modified_time INTEGER, creation_time INTEGER,
  additional_data TEXT);                     -- JSON, 14 keys
CREATE TABLE NodeRelations (source_uuid TEXT, target_uuid TEXT, relation_type TEXT,
  PRIMARY KEY (source_uuid, target_uuid));   -- hierarchy: 13 FOLDER relations
```

### New: `/var/local/ksdk.asset.db` (626688 B, `user_version` **45**)

```sql
CREATE TABLE Nodes (            -- 49 columns; notebook-relevant ones:
  INTERNAL_ID, ASSET_ID UNIQUE, TYPE, ASIN, TITLE, TITLE_COLLATION,
  PARENT_ASSET_ID, PARENT_TYPE, PARENT_FOLDER_ID, PARENT_FOLDER_INTERNAL_ID,
  LOCATION, MIMETYPE, THUMBNAIL, SYNC_STATE, ORIGIN, DOWNLOAD_STATE, ARCHIVE,
  SEARCH_METADATA, ADDITIONAL_DATA, CREATION_DATE, MODIFICATION_DATE,
  LAST_ACCESS_TIME, LAST_OPEN_TIME, READ_STATE, SUB_TYPE, VERSION, ROW_REVISION,
  TOTAL_SIZE_ON_DISK, SYSTEM_HIDDEN, USER_HIDDEN, ...);
CREATE TABLE Folders (FOLDER_ID, TITLE, TITLE_COLLATION, PARENT_FOLDER_ID,
  POSITION_WITHIN_PARENT, CREATION_DATE, MODIFICATION_DATE, SYNC_STATE, ...);
CREATE TABLE Tags (...); CREATE TABLE ContentTag (...);
CREATE TABLE Profiles (...); CREATE TABLE ProfileNodes (...);
```

Supporting stores: `ksdk.asset.audit.db` (`asset_db_backup` with
`backup_schema_version`/`requester_schema_version`, `sync_markers` — empty at
capture), `ksdk.asset.setting.db` (`CollatorLocale`,
`FastSyncSyncStateDrainCompleted`), and the old `ksdk.content.setting.db`
(`LastOpenedItem`, `LocalLostNotebooksDetectionLastJobRun`,
`UpSyncMetadataLastJobRun`).

### Column / field mapping (old → new)

| meaning | `ksdk.content.db` | `ksdk.asset.db` |
| --- | --- | --- |
| identity | `Nodes.uuid` | `Nodes.ASSET_ID` |
| kind | `Nodes.node_type` (`STANDALONE_NOTEBOOK`, `FOLDER`, `QUICK_NOTES`) | `Nodes.TYPE` (`NOTEBOOK`, `QUICK_NOTES`, `BOOK`, `DOCUMENT`, `SAMPLE`, `AUDIOBOOK`, `DICTIONARY`) |
| title | `title_collation` (+ `title` inside JSON) | `TITLE` and `TITLE_COLLATION` (title JSON key still authoritative for display) |
| parent | `NodeRelations.source_uuid` → `target_uuid` | `PARENT_ASSET_ID` / `PARENT_FOLDER_ID` (+ `Folders`) |
| created / modified | `creation_time`, `last_modified_time` | `CREATION_DATE`, `MODIFICATION_DATE` (same values, same epoch) |
| last read | `last_access_time` | `LAST_ACCESS_TIME`, `LAST_OPEN_TIME` |
| file path | none (implicit `.notebooks/<uuid>/nbk`) | `LOCATION` (empty string for notebooks — still implicit) |
| cover | JSON `thumbnail_location` = absolute `/mnt/us/.notebooks/thumbnails/<id>.png` | JSON `thumbnail_location` = bare `<id>.png`; column `THUMBNAIL` same bare name |
| cover mode | JSON `standalone_thumbnail_preference` (`FIRST_PAGE`) | same key, new notebooks use `CURRENT_PAGE` |
| sync | JSON `sync_status: "SYNCED"` | dropped; `SYNC_STATE` column (`SYNCED`) |
| health | JSON `notebook_health_state: "INVALID"` (legacy rows) | JSON `notebook_health_state: "HEALTHY"`; `"CORRUPTED"` is queried by the UI |
| extra JSON | 14 keys total | 26 keys: adds `file_size`, `total_member_count`, `current_reading_position`, `max_reading_position`, `percent_read`, `title_pronunciation`, `pdoc_conversion_status`, `read_state_origin`, `cover_aspect_ratio`, `sub_type`, `version`, `sourceMimeType`, `has_ads`, `credit` |

Old JSON (legacy row):

```json
{"title":"Angielski","notebook_template":"medium_rule_1860x2480",
 "thumbnail_location":"/mnt/us/.notebooks/thumbnails/28668d5c-....png",
 "children_count":0,"current_reading_page":5,"total_page":6,
 "standalone_thumbnail_preference":"FIRST_PAGE","delete_state":0,
 "sync_status":"SYNCED","incompatible_software_version":"",
 "notebook_health_state":"INVALID","hide_recovered_badge":0,
 "notebook_incomplete":false,"notebook_metadata_health_state":"HEALTHY"}
```

New JSON (asset.db row):

```json
{"title":"Notebook 1","file_size":0,"current_reading_page":1,"total_page":1,
 "children_count":-1,"total_member_count":0,"current_reading_position":0,
 "max_reading_position":0,"title_pronunciation":"","percent_read":0,
 "pdoc_conversion_status":0,"read_state_origin":0,"cover_aspect_ratio":0,
 "notebook_template":"plain","standalone_thumbnail_preference":"CURRENT_PAGE",
 "delete_state":0,"incompatible_software_version":"","hide_recovered_badge":false,
 "notebook_incomplete":false,"notebook_health_state":"HEALTHY",
 "notebook_metadata_health_state":"HEALTHY","sub_type":0,"version":"",
 "sourceMimeType":"","has_ads":0,"credit":""}
```

The hierarchy model also changed: `NodeRelations` rows are replaced by parent
columns plus a real `Folders` table (`FOLDER_ID`, `PARENT_FOLDER_ID`, ordering,
sync state) — and `ksdk.asset.db` also holds books/documents, so it is the
single asset repository replacing `cc.db` + `ksdk.content.db`.

`KPPMainAppV2` still queries both stores, which is why both must be kept:

```
WHERE node_type = 'STANDALONE_NOTEBOOK'      -- ksdk.content.db (legacy list)
WHERE TYPE IN ("NOTEBOOK", "QUICK_NOTES")    -- ksdk.asset.db (new list)
AND json_extract(additional_data, '$.notebook_health_state') = 'CORRUPTED'
```

## 5. Migration: what actually happens, both directions

**Forward (old → new) is a live double write, not a bulk move.** The three
notebooks created after 5.20.3 appear in *both* databases with identical
timestamps:

```
3644a77c | content: ('studio export test', 1796282111, 1796541444, STANDALONE_NOTEBOOK)
         | asset:   (' studio export test ', NOTEBOOK, 1796282111, 1796541444)
d64abbeb | content: ('Notebook 2', 1796634747, 1796634939)  asset: same timestamps
c9da283b | content: ('Notebook 1', 1796652709, 1796652711)  asset: same timestamps
```

Backfill of pre-upgrade notebooks has **not** happened yet: the nine
Sep/Oct notebooks are absent from `ksdk.asset.db` (`count = 0` for
`28668d5c…`, `7821f5b7…`). Migration machinery is present and active:
`/var/local/ASSET_DB_MIGRATION` (0 bytes, rewritten continuously),
`/var/local/migration_attempt.counter` = 1451, `IgniteBackfillStatus`,
`IgniteDoubleWriteBackfillAndValidationComplete`,
`IgniteDoubleWriteBackfillAndValidationSuccessful`, `LIBRARY_REARCH_READY`,
and `cc.db` `AuditLog` rows with `requestType='DOUBLE_WRITE'` /
`'MERGE_CHANGE'`, `status='PENDING'`, `version=5`, all `changeType='LIBRARY_ITEM'`
(books, not notebooks).

The folder hierarchy did not migrate cleanly: `ksdk.content.db` has `<user-folder>`
with 7 children, while `ksdk.asset.db` has a separate `<user-folder> (1)` folder with
**0** children — a duplicate name created on migration, hierarchy still empty.
(The same JSON key set difference is visible: the three new notebooks' rows in
`ksdk.content.db` still carry the old 14-key JSON, while their `ksdk.asset.db`
rows carry 26 keys.)

**Backward (new → old) works for the notebook itself.** Because the `nbk` file
is byte-format-identical and `ksdk.content.db` keeps a row for every notebook —
including the three new ones — old firmware/tools that read `.notebooks/<id>/nbk`
plus `ksdk.content.db` can still open and edit everything. What cannot go back:

- `ksdk.asset.db`-only data: the `Folders` table (e.g. `<user-folder> (1)`),
  `Tags`/`ContentTag`, `Profiles`, and the 12 extra JSON fields
  (`percent_read`, `current_reading_position`, `origin`, `has_ads`, …).
- The richer asset columns (`LOCATION`, `ORIGIN`, `SUB_TYPE`, `VERSION`).
- Any notebook that exists *only* in `ksdk.asset.db`. That is true of Quick
  notes here (`QUICKNOTES!!notebook` is not a `Nodes` row in
  `ksdk.content.db`), so Quick notes is the concrete case at risk on a
  downgrade.

`/var/local/incompatible.annotation.notebooks.db`
(`IncompatibleAnnotationNotebooks(Key, ID)` — 0 rows here) is the firmware's own
mechanism for book-annotation notebooks that a given build cannot open, i.e.
version skew is anticipated for the per-book kind, not for standalone ones.

Practical rule for tooling: **write the `nbk`, never the catalogs.** The catalogs
are owned by the running firmware and are rewritten at notebook close
(`SyncTableSaveStatus:success`). A converted `nbk` dropped into
`.notebooks/<uuid>/` is visible to both systems through their own catalogs, but
registering a *new* notebook requires the firmware (or writing both
`ksdk.content.db` and `ksdk.asset.db`, which is unverified).

## 6. Reproducible read-only commands

```sh
# container layout
ssh ... 'cd /mnt/us/.notebooks; for f in */nbk; do echo -n $f; echo -n :; stat -c %s $f | tr -d \n; echo -n :; od -An -tx1 -j1024 -N4 $f; done'
# catalogs (copy off the device, inspect locally)
scp ... root@<kindle>:/var/local/ksdk.content.db /var/local/ksdk.asset.db .
python - <<'EOF'   # unwrap fingerprints, then sqlite3
EOF
# full Ion decode of a notebook (kfxlib), one fingerprinted nbk per argument:
#   kppmods/.cache/tools/inspect-nbk.py  (kept locally, not committed)
wsl -e python3 /mnt/c/Users/<you>/Desktop/kindle-modding/kppmods/.cache/tools/inspect-nbk.py
```

Useful one-liners inside the spoold copies: `pragma user_version` (0 vs 45),
`select count(*) from Nodes where node_type='STANDALONE_NOTEBOOK'` (12),
`select TYPE,count(*) from Nodes group by TYPE` (3 NOTEBOOK, 1 QUICK_NOTES).

## 7. Limitations

- Read-only session: nothing was written, and no notebook was opened on screen,
  so "the UI shows both sets" is inferred from the dual SQL in `KPPMainAppV2`,
  not from a visual check.
- Five notebooks were fully decoded; the other 60 were only checked at the
  container level (fingerprint header + size). Individual legacy notebooks could
  theoretically carry a different `capabilities` value; none sampled did.
- `ksdk.asset.db` `user_version` 45 belongs to this build. A schema change on a
  later firmware would shift columns; re-run the `pragma`/`table_info` checks.
- `migration_attempt.counter` = 1451 is recorded as observed; it is not proven
  to be a retry count for these two catalogs.
- The 5.20.1 emulator instance used for earlier work was deleted on 2026-12-07,
  so the pre-5.20.3 behaviour could not be reproduced; the "old" side is
  reconstructed from this device's legacy rows and from the plugin's
  `scribe-studio`/`scribesource.lua` reference implementation.

## 8. References

- Old-system reference: `C:\Users\<you>\Desktop\notebook.koplugin\scribe-studio\`
  (`scribe-convert.py` — "a file literally named `nbk` inside
  `.notebooks/<id>!!PDOC!!notebook/` is Amazon KDF: SQLite plus Ion";
  `amazon_export.py` — fragments/Ion writer, `legacy-kdf-sqlite` in
  `amazon_transfer.py`).
- Reader side of the same format: `lua/scribesource.lua` (`Source.root =
  /mnt/us/.notebooks`, `Source.catalog = /var/local/ksdk.content.db`),
  `lua/scribenative.lua`.
- This device: 5.20.3, `KPPMainAppV2` 56646064 B dated 2026-11-27; `.notebooks`
  = 65 `nbk` files, 68 directories.

## 9. Commit

Knowledge-only change; no code was modified. This note and the README index entry
were committed as `4ce5195` ("Document Scribe notebook storage: legacy catalog vs
asset DB").
