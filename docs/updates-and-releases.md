# Updates and releases

[← README](../README.md) · [All docs](README.md)

MacSide can update itself, or you can update it from a terminal. Both paths are
safe to run offline.

## Updating from the app

The **Updates** tab checks the GitHub releases API for a newer release.

It can install automatically at launch, and it stages a full app replacement for
the next launch.

State lives outside the app bundle, so tokens and device approvals survive an
update.

## Updating from a terminal

The manual path still works:

```bash
zsh scripts/update.sh
```

Or double-click `update.command`.

An offline check never blocks. Here is what the updater does:

- A clean Git checkout fast-forwards with `git pull --ff-only`.

- A ZIP install checks the ETag and downloads `MacSide.zip`.

- ZIP entries that are symlinks or try path traversal are rejected.

- The Developer ID signature and notarization are verified against the expected
  Team ID in `MACSIDE_TEAM_ID`.

- `.state` is preserved.

- Runtime files, scripts, and the app are replaced.

- `release-etag` is saved.

A failed check stops the update before anything is replaced.

## Environment overrides

These variables change the update behavior:

- `MACSIDE_UPDATE_API`

- `MACSIDE_RELEASE_URL`

- `MACSIDE_TEAM_ID`

- `MACSIDE_MANIFEST_URL` — an HTTPS SHA-256 manifest

- `MACSIDE_TOKEN`

- `MACSIDE_PORT`

- `MACSIDE_STATE_DIR`

- `MACSIDE_SKIP_APP_BUILD` — also accepts `MACSIDE_SKIP_LAUNCHER_BUILD`

## What a release contains

Tagged releases publish three files:

- **MacSide.zip** — recommended. A single drag-to-Applications app.

- **MacSide.zip** — the scriptable full layout.

- **SHA256SUMS** — checksums for verifying downloads.

The DMG contains only `MacSide.app` and an Applications shortcut.

`.github/workflows/release.yml` builds on `v*` tags through
`scripts/make-release.sh` and `scripts/make-dmg.sh` with `MACSIDE_ALLOW_UNSIGNED=1`.
That lets releases publish without an Apple Developer account.

Verify your download with `SHA256SUMS`.

`curl` downloads avoid browser quarantine. Apps downloaded through a browser may
need a one-time
`xattr -dr com.apple.quarantine /Applications/MacSide.app`, or you can
right-click → **Open**.

## Signed distribution

For signed and notarized distribution, provide Apple credentials and run
`scripts/sign-and-notarize.sh`.

In-app auto-updates enforce signature and Team ID checks when `MACSIDE_TEAM_ID`
is configured.
