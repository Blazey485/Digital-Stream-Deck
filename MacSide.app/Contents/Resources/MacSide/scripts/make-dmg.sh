#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Build a drag-to-Applications DMG containing MacSide.app.
#
# The app bundle itself is already self-contained; this script only packages it
# in the familiar "drop into Applications" installer layout. By default it
# verifies signature/notarization; set MACSIDE_ALLOW_UNSIGNED=1 to build an
# unsigned/community DMG (no Apple Developer account needed).
set -eu

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP="$APP_DIR/MacSide.app"
OUT="${1:-$APP_DIR/MacSide.dmg}"
TEAM_ID="${MACSIDE_TEAM_ID:-${APPLE_TEAM_ID:-}}"
ALLOW_UNSIGNED="${MACSIDE_ALLOW_UNSIGNED:-0}"
HELPER="$APP_DIR/scripts/verify-release.sh"
case "$OUT" in
    /*) ;;
    *) OUT="$APP_DIR/$OUT" ;;
esac

SKIP_APP_BUILD="${MACSIDE_SKIP_APP_BUILD:-${MACSIDE_SKIP_LAUNCHER_BUILD:-0}}"
if [ "$SKIP_APP_BUILD" != "1" ] \
    && { [ ! -x "$APP/Contents/MacOS/MacSide" ] \
         || [ "$APP_DIR/core/app/MacSideApp.m" -nt "$APP/Contents/MacOS/MacSide" ] \
         || [ "$APP_DIR/core/Logo.png" -nt "$APP/Contents/MacOS/MacSide" ] \
         || [ "$APP_DIR/scripts/build-app.sh" -nt "$APP/Contents/MacOS/MacSide" ] \
         || [ "$APP_DIR/scripts/make-icon.py" -nt "$APP/Contents/MacOS/MacSide" ]; }; then
    /bin/zsh "$APP_DIR/scripts/build-app.sh"
fi

if [ "$ALLOW_UNSIGNED" != "1" ]; then
    [ -n "$TEAM_ID" ] || { echo "make-dmg: set MACSIDE_TEAM_ID (or APPLE_TEAM_ID), or use MACSIDE_ALLOW_UNSIGNED=1 for local builds." >&2; exit 1; }
    [ -f "$HELPER" ] || { echo "make-dmg: verification helper is missing." >&2; exit 1; }
    /bin/zsh "$HELPER" verify-app "$APP" "$TEAM_ID" || exit 1
fi

TMP="$(/usr/bin/mktemp -d /tmp/macside-dmg.XXXXXX)"
trap '/bin/rm -rf "$TMP"' EXIT
STAGE="$TMP/stage"
/bin/mkdir -p "$STAGE"
/usr/bin/ditto "$APP" "$STAGE/MacSide.app"
/bin/ln -s /Applications "$STAGE/Applications"

# Keep the download small and clean; the full runtime is already inside the app.
/bin/rm -f "$OUT"
/usr/bin/hdiutil create -volname MacSide -srcfolder "$STAGE" -ov -format UDZO "$OUT" >/dev/null
echo "$OUT"
