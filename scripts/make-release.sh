#!/bin/zsh
# Build PhoneSide.zip with only the files needed to run the app.
set -eu

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$APP_DIR/PhoneSide.zip}"
case "$OUT" in
    /*) ;;
    *) OUT="$APP_DIR/$OUT" ;;
esac

# Keep the committed universal binary current with its source. Signing sets a
# newer timestamp, so a signed app is never accidentally rebuilt here.
if [ "${PHONESIDE_SKIP_LAUNCHER_BUILD:-0}" != "1" ] \
    && { [ ! -x "$APP_DIR/PhoneSide.app/Contents/MacOS/PhoneSide" ] \
         || [ "$APP_DIR/launcher/PhoneSideLauncher.m" -nt "$APP_DIR/PhoneSide.app/Contents/MacOS/PhoneSide" ]; }; then
    /bin/zsh "$APP_DIR/scripts/build-launcher.sh"
fi

TMP="$(/usr/bin/mktemp -d /tmp/phoneside-release.XXXXXX)"
trap '/bin/rm -rf "$TMP"' EXIT
STAGE="$TMP/PhoneSide"
/bin/mkdir -p "$STAGE/scripts"

for name in server.py panel.html Brewfile README.md TLDR.md LICENSE \
    INSTALL.txt start.command update.command; do
    /bin/cp "$APP_DIR/$name" "$STAGE/$name"
done

# ditto preserves code signatures and notarization tickets on the app bundle.
/usr/bin/ditto "$APP_DIR/PhoneSide.app" "$STAGE/PhoneSide.app"
/bin/cp "$APP_DIR"/scripts/*.sh "$STAGE/scripts/"

# Build-time scripts are not needed by people who download the release.
/bin/rm -f "$STAGE/scripts/make-release.sh" \
    "$STAGE/scripts/build-launcher.sh" \
    "$STAGE/scripts/sign-and-notarize.sh"
/usr/bin/find "$STAGE" -name '__pycache__' -type d -exec /bin/rm -rf {} + 2>/dev/null || true
/usr/bin/find "$STAGE" -name '.DS_Store' -type f -exec /bin/rm -f {} + 2>/dev/null || true

/bin/rm -f "$OUT"
/usr/bin/ditto -c -k --sequesterRsrc --keepParent "$STAGE" "$OUT"
echo "$OUT"
