#!/bin/zsh
# Build MacSide.zip with only the files needed to run the app.
set -eu

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$APP_DIR/MacSide.zip}"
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

/bin/rm -f "$OUT"
/usr/bin/ditto -c -k --sequesterRsrc --keepParent "$STAGE" "$OUT"
echo "$OUT"
