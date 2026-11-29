#!/bin/zsh
# Build the native MacSide control-panel app and bundle the full project into
# Contents/Resources/MacSide. The Python runtime stays stdlib-only.
set -eu

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP="$APP_DIR/MacSide.app"
SRC="$APP_DIR/core/app/MacSideApp.m"
OUT="$APP/Contents/MacOS/MacSide"
RESOURCES="$APP/Contents/Resources/MacSide"
PLIST="$APP/Contents/Info.plist"

[ -f "$SRC" ] || { echo "Missing $SRC" >&2; exit 1; }
/bin/mkdir -p "${OUT:h}" "$RESOURCES"

TMP="$(/usr/bin/mktemp -d /tmp/macside-app.XXXXXX)"
trap '/bin/rm -rf "$TMP"' EXIT

/usr/bin/clang -fobjc-arc -framework Foundation -framework AppKit -framework QuartzCore \
    -arch arm64 -arch x86_64 -mmacosx-version-min=11.0 \
    "$SRC" -o "$TMP/MacSide"
/bin/cp "$TMP/MacSide" "$OUT"
/bin/chmod 755 "$OUT"

# Make this a normal visible app with a window, not the old menu-bar launcher.
/usr/bin/plutil -replace LSUIElement -bool NO "$PLIST"
/usr/bin/plutil -replace CFBundleIdentifier -string local.macside.app "$PLIST"
/usr/bin/plutil -replace CFBundleShortVersionString -string 1.1.0 "$PLIST"
/usr/bin/plutil -replace CFBundleVersion -string 1.1.0 "$PLIST"
/usr/bin/plutil -replace LSMinimumSystemVersion -string 11.0 "$PLIST"
/usr/bin/plutil -replace NSHighResolutionCapable -bool YES "$PLIST"

# Copy only source/runtime files. State, git metadata, old archives, and the
# app bundle itself never go inside the app.
/bin/rm -rf "$RESOURCES"
/usr/bin/ditto "$APP_DIR/core" "$RESOURCES/core"
/usr/bin/ditto "$APP_DIR/scripts" "$RESOURCES/scripts"
for name in README.md TLDR.md INSTALL.txt Brewfile LICENSE install-helpers.command start.command update.command; do
    [ -e "$APP_DIR/$name" ] && /bin/cp -p "$APP_DIR/$name" "$RESOURCES/$name"
done
/bin/chmod +x "$RESOURCES/Brewfile" "$RESOURCES"/*.command "$RESOURCES"/scripts/*.sh 2>/dev/null || true
/usr/bin/find "$RESOURCES" -name '__pycache__' -type d -exec /bin/rm -rf {} + 2>/dev/null || true
/usr/bin/find "$RESOURCES" -name '.DS_Store' -type f -exec /bin/rm -f {} + 2>/dev/null || true
[ -d "$RESOURCES/.state" ] && /bin/rm -rf "$RESOURCES/.state" || true

echo "Built $OUT"
/usr/bin/file "$OUT" | /usr/bin/sed 's/^/  /'
echo "Bundled runtime at $RESOURCES"
