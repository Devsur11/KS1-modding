# Hide all Amazon Home book ads — 2026-11-12

## Result and scope

`hide-home-ads` 1.0.0 hides Amazon book merchandising cards on the Home tab:
the recommendation carousels, product cards, author-follow cards, campaign
cards and the Kindle+ announcement. It also removes the feed page scrollbar and
the stock Back to top card. It keeps the user's Owned content (Quick notes, Jump
back in, Recently added), the welcome/setup cards, feature tips and system
banners.

Verified on the real Kindle (Scribe 1, firmware 5.20.1.0.2) with a read-only
framebuffer copy: before deployment Home showed 12 book cards (11 with template
18, one with template 5) plus template 13; after reload the recommendation rows,
scrollbar and Back to top were gone, with no stock “problem loading” message.
`kppmod status` reported `homeFeed: 1350`, `homeFeedLegacy: 1272`,
`homeScroll: 1276`, zero native errors, no pending jobs, and only `ui:ready`
(no `ui:error`).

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
5. **Filtering `state.cardList` removed the scrollbar and triggered fallbacks.**
   Collapsing the feed to an empty or Back-to-top-only list made the stock
   renderer show “There was a problem loading the Home feed” and drop the
   scrollbar margin. The final version keeps the complete card list, hides ads
   and `BackToTop` at the card factory, and collapses the recommendation feed to
   one page. A 65 px right margin on the root view keeps the centered content at
   the scrollable layout's x position.
6. **Kept cards were misclassified by `CardData.templateId`.** The library card
   can carry an id that also appears on an ad card. The filter now treats
   `Template` as authoritative and only consults `templateId` when `Template` is
   absent.
7. **The reported misalignment was user scrolling.** The user later confirmed
   that the shifted “Recently added” row was their horizontal scroll position,
   not this extension. The final layout was accepted as-is.

## Final implementation

Code in the separate `kppmods/` checkout on branch
`kindle-modding/retitle-workplace` (see the follow-up commit for the final
one-page layout):

- `extensions/hide-home-ads/` — manifest, filter, entry point and README.
- `tools/hermes/signatures.py` — optional signatures `homeFeed`,
  `homeFeedLegacy` and `homeScroll`.
- `src/runtime/hermes/tables.inc` — regenerated native discovery metadata.
- `release.json` — extension added to the normal build.
- `tools/check-hide-home-ads.cjs` — filter, both Home classes, one-page path,
  root margin and lifecycle checks.

The extension patches `render` on every resolved Home class, then wraps that
instance's `_cardTemplateFactory` once. Ad cards are matched by `Template`
(`Template2/5/9/12/13/14/17/18/20/21/26/49Card`); `CardData.templateId` is only a
fallback when `Template` is absent. It hides `BackToTop` too. When the feed is
only ads plus the library card, it keeps the complete list, collapses
`slidingWindow` to one page, and adds a 65 px right margin to the root view. This
removes the scrollbar and Back to top without the stock “problem loading” view
and without moving the content's left x. It never inspects book titles, authors,
covers or the whole feed.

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

- `Quick notes`, `Jump back in`, `Recently added` remain visible.
- Recommendation rows, the Kindle+ announcement, the page scrollbar and the
  stock Back to top are gone.
- The stock “There was a problem loading the Home feed” view does not appear.
- Root right margin 65 px keeps the centered content at the scrollable layout's
  x; the left content edge remains at the stock position. The user accepted the
  final layout.
- `kppmod status`: `homeFeed: 1350`, `homeFeedLegacy: 1272`,
  `homeScroll: 1276`, native errors 0, pending jobs empty.
- `kppmod --request state`: only `ui:ready`, no `ui:error`.
- `kppmod list`: all 16 packages available; the six previously disabled ones
  (antidox, fake-registration, launcher, quick-settings, status-items,
  workplace-tab) still report `enabled: false`.
- Local check: `Home ad filter, scrollbar pad, passthrough and disposal checks
  passed`; ESLint and Prettier clean.

Artifacts are local and untracked in `kppmods/.cache/home-ads/` (before/after
framebuffer PNGs, sanitized card summaries). Do not commit raw Home responses,
screenshots or device backups.

## Limits and rollback

- Future Amazon template formats may need another name in `filter.js`; unknown
  templates pass through.
- The extension hides cards after the feed data loads; a very brief first paint
  could in theory show an ad before the instance guard runs. Not observed.
- The 65 px root margin is the observed scrollbar gap on Scribe 1 at default
  scale; a different display scale may need adjustment.
- The first paint of a newly opened Home session briefly shows the stock layout
  before the render guard settles. Not observed as a flash on e-ink.
- Disable `hide-home-ads` and apply changes to restore stock rendering. The
  pre-deploy PC backup is `backups/kindle-backup-20261112-221622.tgz`; the
  device-side backup is `/mnt/us/.eink-sdk-backup-20261112-221622`. There is no
  automatic opkg rollback.
- After a reboot, the runtime is gone from RAM; re-run activate +
  `kppmods-start` with the user's permission.
