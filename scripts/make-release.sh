#!/bin/zsh
# Build MacSide.zip with only the files needed to run the app, plus SHA256SUMS.
#
# Publishing gate: by default this script refuses to package an app that is not
# signed with the expected Team ID and notarized (checked with codesign/spctl).
# MACSIDE_TEAM_ID (or APPLE_TEAM_ID) supplies the expected Team ID. For local
# development only, MACSIDE_ALLOW_UNSIGNED=1 skips the gate; never use it for a
# release that will be published. The workflow signs/notarizes first, then
# calls this script with the real Team ID.
set -eu

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP="$APP_DIR/MacSide.app"
OUT="${1:-$APP_DIR/MacSide.zip}"
TEAM_ID="${MACSIDE_TEAM_ID:-${APPLE_TEAM_ID:-}}"
ALLOW_UNSIGNED="${MACSIDE_ALLOW_UNSIGNED:-0}"
HELPER="$APP_DIR/scripts/verify-release.sh"
case "$OUT" in
    /*) ;;
    *) OUT="$APP_DIR/$OUT" ;;
esac

# Keep the committed universal app current with its source. Signing sets a
# newer timestamp, so a signed app is never accidentally rebuilt here.
SKIP_APP_BUILD="${MACSIDE_SKIP_APP_BUILD:-${MACSIDE_SKIP_LAUNCHER_BUILD:-0}}"
if [ "$SKIP_APP_BUILD" != "1" ] \
    && { [ ! -x "$APP_DIR/MacSide.app/Contents/MacOS/MacSide" ] \
         || [ "$APP_DIR/core/app/MacSideApp.m" -nt "$APP_DIR/MacSide.app/Contents/MacOS/MacSide" ] \
         || [ "$APP_DIR/core/Logo.png" -nt "$APP_DIR/MacSide.app/Contents/MacOS/MacSide" ] \
         || [ "$APP_DIR/scripts/build-app.sh" -nt "$APP_DIR/MacSide.app/Contents/MacOS/MacSide" ] \
         || [ "$APP_DIR/scripts/make-icon.py" -nt "$APP_DIR/MacSide.app/Contents/MacOS/MacSide" ]; }; then
    /bin/zsh "$APP_DIR/scripts/build-app.sh"
fi

# Never publish an unsigned or unnotarized artifact. Local development can
# opt out explicitly; see the header comment.
if [ "$ALLOW_UNSIGNED" != "1" ]; then
    if [ -z "$TEAM_ID" ]; then
        echo "make-release: set MACSIDE_TEAM_ID (or APPLE_TEAM_ID), or use MACSIDE_ALLOW_UNSIGNED=1 for local builds." >&2
        exit 1
    fi
    if [ ! -f "$HELPER" ]; then
        echo "make-release: verification helper is missing." >&2
        exit 1
    fi
    /bin/zsh "$HELPER" verify-app "$APP" "$TEAM_ID" || exit 1
fi

TMP="$(/usr/bin/mktemp -d /tmp/macside-release.XXXXXX)"
trap '/bin/rm -rf "$TMP"' EXIT
STAGE="$TMP/MacSide"
/bin/mkdir -p "$STAGE/core" "$STAGE/scripts"

# Runtime stays in one core/ folder. Docs stay at the top level so they are
# easy to find in the ZIP, just like on GitHub.
for name in server.py panel.html panel.css panel.js Logo.png manifest.webmanifest sw.js LICENSE; do
    /bin/cp "$APP_DIR/core/$name" "$STAGE/core/$name"
done
for name in README.md TLDR.md INSTALL.txt Brewfile install-helpers.command; do
    /bin/cp -p "$APP_DIR/$name" "$STAGE/$name"
done
/bin/cp "$APP_DIR/start.command" "$APP_DIR/update.command" "$STAGE/"

# ditto preserves code signatures and notarization tickets on the app bundle.
/usr/bin/ditto "$APP_DIR/MacSide.app" "$STAGE/MacSide.app"
/bin/cp "$APP_DIR"/scripts/*.sh "$STAGE/scripts/"

# Build-time scripts are not needed by people who download the release.
/bin/rm -f "$STAGE/scripts/make-release.sh" \
    "$STAGE/scripts/build-app.sh" \
    "$STAGE/scripts/build-launcher.sh" \
    "$STAGE/scripts/sign-and-notarize.sh"
/usr/bin/find "$STAGE" -name '__pycache__' -type d -exec /bin/rm -rf {} + 2>/dev/null || true
/usr/bin/find "$STAGE" -name '.DS_Store' -type f -exec /bin/rm -f {} + 2>/dev/null || true

/bin/rm -f "$OUT" || exit 1
/usr/bin/ditto -c -k --sequesterRsrc --keepParent "$STAGE" "$OUT" || exit 1

# Publish a SHA-256 manifest beside the ZIP. Updates download it over HTTPS
# (MACSIDE_MANIFEST_URL or the SHA256SUMS asset) and verify every listed file.
MANIFEST="${OUT:h}/SHA256SUMS"
MANIFEST_TMP="$TMP/SHA256SUMS"
(
    set -o pipefail
    cd "$TMP" || exit 1
    /usr/bin/find MacSide -type f ! -name '.DS_Store' ! -name '._*' -print0 \
        | /usr/bin/sort -z \
        | /usr/bin/xargs -0 -r /usr/bin/shasum -a 256
) > "$MANIFEST_TMP" || {
    echo "make-release: could not hash release files." >&2
    exit 1
}
(
    cd "${OUT:h}" || exit 1
    /usr/bin/shasum -a 256 "${OUT:t}"
) >> "$MANIFEST_TMP" || {
    echo "make-release: could not hash the ZIP." >&2
    exit 1
}
/bin/cp "$MANIFEST_TMP" "$MANIFEST" || exit 1
echo "$OUT"
echo "$MANIFEST"
