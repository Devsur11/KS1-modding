# 11. Development

This page is for changing extensions. A first install does not need it.

## 11.1 Add an extension

1. Create `kppmods/extensions/<name>/manifest.json` and its UI/native sources.
2. Add `<name>` to the `extensions` array in `kppmods/release.json`.
3. Rebuild with `--sync-from-windows` and redeploy.

Because `kppmods` is a submodule pinned to a branch, commit the change in the
submodule and push it to the fork, then commit the new gitlink in this repo.
See [10-reference.md](10-reference.md#101-submodule-workflow).

**Success:** the build output contains
`usr/lib/kppmods/extensions/<id>/manifest.json`, and `kppmod status` shows the
extension after deploy.

## 11.2 Browser workbench (no device)

UI work can be previewed without building ARM code:

```sh
cd kppmods
npm run dev -- --package scribe-toolkit
# open http://127.0.0.1:4173
```

Use Node 24. The workbench stores settings in localStorage and simulates the
extension inspector; it does not exercise native patches or real LIPC calls.
Always verify those on the device or emulator.

**Success:** the page loads at `http://127.0.0.1:4173` and the selected package
activates in the inspector.

## 11.3 Adding a tab or settings page

- Register UI with `extension.tabs.add({ id, title, component })`.
- Hide or rename stock items with `extension.tabs.hide(id)` /
  `extension.tabs.retitle(id, title)`.
- Persist settings with `useSetting(key, default)` from `@kppmods/react`.
- Use `react-kindle` components (`KindleProvider`, `Button`, `Text`), not
  browser `div`/`button`.
- Register disposers via the `activate` return value or `extension.onDispose`.

Full API reference: `kppmods/docs/extensions.md`,
`kppmods/docs/extension-api.md`, `kppmods/docs/manifest.md`.
