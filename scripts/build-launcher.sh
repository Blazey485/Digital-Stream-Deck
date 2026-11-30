#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Compile the universal MacSide.app main executable from launcher/*.m.
set -eu

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$APP_DIR/core/launcher/MacSideLauncher.m"
OUT="$APP_DIR/MacSide.app/Contents/MacOS/MacSide"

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
