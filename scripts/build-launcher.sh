#!/bin/zsh
# Compile the universal PhoneSide.app main executable from launcher/*.m.
set -eu

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$APP_DIR/core/launcher/PhoneSideLauncher.m"
OUT="$APP_DIR/PhoneSide.app/Contents/MacOS/PhoneSide"

[ -f "$SRC" ] || { echo "Missing $SRC" >&2; exit 1; }
/bin/mkdir -p "${OUT:h}"

TMP="$(/usr/bin/mktemp -d /tmp/phoneside-launcher.XXXXXX)"
trap '/bin/rm -rf "$TMP"' EXIT

/usr/bin/clang -fobjc-arc -framework Foundation -framework AppKit \
    -arch arm64 -arch x86_64 -mmacosx-version-min=11.0 \
    "$SRC" -o "$TMP/PhoneSide"

/bin/cp "$TMP/PhoneSide" "$OUT"
/bin/chmod 755 "$OUT"
echo "Built $OUT"
/usr/bin/file "$OUT" | /usr/bin/sed 's/^/  /'
