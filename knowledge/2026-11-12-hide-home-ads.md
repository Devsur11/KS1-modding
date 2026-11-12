# Hide all Amazon Home book ads — 2026-11-12

## Result and scope

`hide-home-ads` 1.0.0 hides Amazon book merchandising cards on the Home tab:
the recommendation carousels, product cards, author-follow cards, campaign
cards and the Kindle+ announcement. It keeps the user's Owned content (Quick
notes, Jump back in, Recently added), the welcome/setup cards, feature tips,
system banners and the stock Back to top link.

Verified on the real Kindle (Scribe 1, firmware 5.20.1.0.2) with a read-only
framebuffer copy: before deployment Home showed 12 book cards (11 with template
18, one with template 5) plus template 13; after reload the recommendation rows
were gone and the stock layout metrics were unchanged. `kppmod status` reported
`homeFeed: 1350`, `homeFeedLegacy: 1272`, zero native errors, no pending jobs,
and only `ui:ready` (no `ui:error`).

## Evidence: the actual card data

Copied read-only from `/var/local/cmm/home` for inspection. Sanitized summary:

| templateId | widgetId | title |
| --- | --- | --- |
| 18 | `WriteonBooks2022` | Write on-page with these books |
| 18 | `SandstoneV2AltEbooksRecommenderStrategy` | Recommended For You |
| 18 | `MoreFromAuthorsYouKnowKindle` | More from authors you know |
| 18 | `wsixnHCUIncrementalKindle` | Books you may like |
| 18 | `ReadingSimilaritiesHome` | Similar to Your Last Read Book |
| 18 | `MoreByAuthorRecommenderStrategy_1` | More by PixelSmart Books |
| 18 | `MoreByAuthorRecommenderStrategy_3` | More by Robert W. Chambers |
| 18 | `QuickReadsForYou` | Quick Reads for You |
| 18 | `GoodreadsShelvesStrategy` | Inspired by your Goodreads shelves |
| 18 | `KURebarV2NonKuWinback` | Try Kindle+ again |
| 18 | `OnlineUnitsBooksUnified` | Top picks for you |
| 5 | `NewReleases` | New Releases in Kindle Store |
| 13 | `KuAnnouncementCard` | Kindle Unlimited is now Kindle+ |

All are `HomeSidekickCard`; `CardData.templateId` carries the number. The
visible "Write On-Page With These Books" row is template 18.

## Root cause and failed approaches

1. **Semantic discovery chose the wrong Home class.** A `homeFeed` signature
   matched module 1350 (FX Home). The device actually renders the legacy Home
   class in module 1272, so patching 1350 had no visible effect. Added a second
   unique signature `homeFeedLegacy` (`HomeParentView_`,
   `ModifiedCardForHome`, `_cardTemplateFactory`) and patch both.
2. **The card helpers are instance properties.** `_cardTemplateFactory`,
   `_resetHome` and `_safeHome` are assigned in the constructors of both Home
   classes, not on their prototypes. Patching `prototype._cardTemplateFactory`
   threw `Unsupported Home card renderer`; logs confirmed the error.
3. **Replacing the module export is too late.** The Home view captures the
   class reference during registration, before extensions activate. Replacing
   `module.default` did not change what rendered.
4. **The host React copy may not be the Home React copy.** Wrapping
   `extension.React.createElement` alone did not intercept the Home card
   elements. Kept only as a best-effort fallback; the per-instance factory guard
   is the reliable mechanism.
5. **Filtering `state.cardList` shifted the layout.** Removing all ad cards
   emptied the paginated scroll container; the stock right scrollbar disappeared
   and the content expanded to the screen edge, so the user reported the content
   as off-centered. Fixed by leaving `state.cardList` and pagination untouched
   and returning `null` from the instance `_cardTemplateFactory`. The scroll
   container keeps its width and margin; measured rule bounds before/after were
   identical (left 137, right 1794).

## Final implementation

Code in the separate `kppmods/` checkout, commit `0dcc9c5` on
`kindle-modding/retitle-workplace`:

- `extensions/hide-home-ads/` — manifest, filter, entry point and README.
- `tools/hermes/signatures.py` — optional signatures `homeFeed` and
  `homeFeedLegacy`.
- `src/runtime/hermes/tables.inc` — regenerated native discovery metadata.
- `release.json` — extension added to the normal build.
- `tools/check-hide-home-ads.cjs` — filter, both Home classes, layout
  passthrough and lifecycle checks.

The extension patches `render` on every resolved Home class, then wraps that
instance's `_cardTemplateFactory` once. Ad cards are matched by `Template`
(`Template2/5/9/12/13/14/17/18/20/21/26/49Card`) or `CardData.templateId`.
Kept cards: `TemplateFromYourLibraryCard`, welcome/OOBE, highlights, banners and
Back to top. It never inspects book titles, authors, covers or the whole feed.

`hide-kindle-plus` remains compatible: it wraps the template-13 component
export; this extension returns `null` before that component is created. Both can
run together, and disposal restores only this extension's `render`/element
patches.

## Reproducible commands

```sh
# from kppmods/
node tools/check-hide-home-ads.cjs
npm run lint
# regenerate discovery metadata in WSL (hermes-dec submodule required)
python3 tools/hermes/generate-tables.py
```

Build (Bootlin kindlehf, max GLIBC 2.34):

```powershell
wsl -d FedoraLinux-44 --exec bash /mnt/c/Users/<you>/Desktop/kindle-modding/build-kindlehf.sh --sync-from-windows
```

The final device update copied only the new `kppmod` binary and the
`hide-home-ads/main.js` file, then ran:

```sh
sh /mnt/us/.eink-sdk/control/activate && /var/run/eink-sdk/usr/bin/kppmods-start
```

Do **not** use the deploy script's payload replacement blindly: it deletes
`/mnt/us/.eink-sdk/usr/lib/kppmods/extensions` and replaces it with `dist`. That
removed seven disabled packages in this session (antidox, fake-registration,
hide-legal, launcher, quick-settings, status-items, workplace-tab). They were
restored from `/mnt/us/.eink-sdk-backup-20261112-221622`; `kppmod list`
confirmed all are available again with their saved disabled states. For future
updates, copy only the changed files or build a dist containing every installed
package.

## Validation and visual evidence

- `HomeQuick notes`, `Jump back in`, `Recently added` remain visible.
- Recommendation rows and the Kindle+ announcement are gone.
- Before/after layout bounds: horizontal rules x=137..1794 in both; the content
  stays centered.
- Stock `Back to top` remains visible at the end of the feed.
- `kppmod status`: `homeFeed: 1350`, `homeFeedLegacy: 1272`, native errors 0,
  pending jobs empty.
- `kppmod --request state`: only `ui:ready`, no `ui:error`.
- Local check: `Home ad filter, render guard, passthrough and disposal checks
  passed`; ESLint and Prettier clean.

Artifacts are local and untracked in `kppmods/.cache/home-ads/` (before/after
framebuffer PNGs, sanitized card summaries). Do not commit raw Home responses,
screenshots or device backups.

## Limits and rollback

- Future Amazon template formats may need another name in `filter.js`; unknown
  templates pass through.
- The extension hides cards after the feed data loads; a very brief first paint
  could in theory show an ad before the instance guard runs. Not observed.
- Back to top stays because it is stock navigation and preserves the feed page.
- Disable `hide-home-ads` and apply changes to restore stock rendering. The
  pre-deploy PC backup is `backups/kindle-backup-20261112-221622.tgz`; the
  device-side backup is `/mnt/us/.eink-sdk-backup-20261112-221622`. There is no
  automatic opkg rollback.
- After a reboot, the runtime is gone from RAM; re-run activate +
  `kppmods-start` with the user's permission.
