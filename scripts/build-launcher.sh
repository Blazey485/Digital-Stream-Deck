#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Compile the universal MacSide.app main executable from launcher/*.m.
set -eu

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$APP_DIR/core/launcher/MacSideLauncher.m"
OUT="$APP_DIR/MacSide.app/Contents/MacOS/MacSide"

# core/launcher is the legacy shell launcher. scripts/build-app.sh writes the
# real control-center binary to this exact path, so running this script by
# accident would silently replace the whole app with the old launcher.
# See docs/project-files.md ("legacy").
if [ "${MACSIDE_BUILD_LEGACY_LAUNCHER:-0}" != "1" ]; then
    echo "build-launcher.sh: refusing to overwrite MacSide.app/Contents/MacOS/MacSide." >&2
    echo "  This builds the LEGACY launcher over the real control-center binary." >&2
    echo "  Use scripts/build-app.sh instead, or set MACSIDE_BUILD_LEGACY_LAUNCHER=1" >&2
    echo "  if you really want the legacy launcher (it will replace the app binary)." >&2
    exit 1
fi

[ -f "$SRC" ] || { echo "Missing $SRC" >&2; exit 1; }
/bin/mkdir -p "${OUT:h}"

TMP="$(/usr/bin/mktemp -d /tmp/macside-launcher.XXXXXX)"
trap '/bin/rm -rf "$TMP"' EXIT

/usr/bin/clang -fobjc-arc -framework Foundation -framework AppKit \
    -arch arm64 -arch x86_64 -mmacosx-version-min=11.0 \
    "$SRC" -o "$TMP/MacSide"

/bin/cp "$TMP/MacSide" "$OUT"
/bin/chmod 755 "$OUT"
echo "Built $OUT"
/usr/bin/file "$OUT" | /usr/bin/sed 's/^/  /'
