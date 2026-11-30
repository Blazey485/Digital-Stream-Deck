# Updates and releases

[← README](../README.md) · [All docs](README.md)

The app's **Updates** tab checks the GitHub releases API, can install
automatically at launch, and stages a full app replacement for the next launch.
State lives outside the bundle, so tokens and device approvals survive. The
manual path `update.command`/`zsh scripts/update.sh` still works: offline never
blocks, clean Git checkouts fast-forward (`git pull --ff-only`), and ZIP installs
check ETag, download `MacSide.zip`, reject symlink/path-traversal ZIP entries,
verify the Developer ID signature and notarization against the expected Team ID
in `MACSIDE_TEAM_ID`, preserve `.state`, replace runtime files/scripts/app, and
save `release-etag`. A failed check stops the update before anything is
replaced. Overrides: `MACSIDE_UPDATE_API`, `MACSIDE_RELEASE_URL`,
`MACSIDE_TEAM_ID`, `MACSIDE_MANIFEST_URL` (HTTPS SHA-256 manifest),
`MACSIDE_TOKEN`, `MACSIDE_PORT`, `MACSIDE_STATE_DIR`,
`MACSIDE_SKIP_APP_BUILD` (also accepts `MACSIDE_SKIP_LAUNCHER_BUILD`).

Tagged releases publish **MacSide.dmg** (recommended, single drag-to-Applications
app), **MacSide.zip** (scriptable full layout), and **SHA256SUMS**. The DMG
contains only `MacSide.app` and an Applications shortcut. `.github/workflows/release.yml`
builds on `v*` tags via `scripts/make-release.sh` and `scripts/make-dmg.sh` with
`MACSIDE_ALLOW_UNSIGNED=1`, so releases can be published without an Apple
Developer account. Verify downloads with `SHA256SUMS`. `curl` downloads avoid
browser quarantine; browser-downloaded apps may need a one-time `xattr -dr
com.apple.quarantine /Applications/MacSide.app` or right-click → Open.

For signed/notarized distribution, provide Apple credentials and run
`scripts/sign-and-notarize.sh`; in-app auto-updates enforce signature/Team ID
verification when `MACSIDE_TEAM_ID` is configured.
