#!/bin/zsh
# Developer ID sign + notarize PhoneSide.app, then rebuild the release ZIP.
#
# Requires an Apple Developer Program account and these environment variables:
#   MACOS_CERTIFICATE        base64-encoded Developer ID Application .p12
#   MACOS_CERTIFICATE_PASSWORD
#   APPLE_ID                 Apple ID used for notarization
#   APPLE_APP_PASSWORD       app-specific password (not the Apple ID password)
#   APPLE_TEAM_ID            Developer Team ID
set -eu

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP="$APP_DIR/PhoneSide.app"

: "${MACOS_CERTIFICATE:?MACOS_CERTIFICATE is required}"
: "${MACOS_CERTIFICATE_PASSWORD:?MACOS_CERTIFICATE_PASSWORD is required}"
: "${APPLE_ID:?APPLE_ID is required}"
: "${APPLE_APP_PASSWORD:?APPLE_APP_PASSWORD is required}"
: "${APPLE_TEAM_ID:?APPLE_TEAM_ID is required}"

TMP="$(/usr/bin/mktemp -d /tmp/phoneside-sign.XXXXXX)"
trap '/bin/rm -rf "$TMP"' EXIT

KEYCHAIN="$TMP/phoneside.keychain-db"
KEYCHAIN_PASSWORD="$(/usr/bin/openssl rand -base64 32)"
/usr/bin/security create-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
/usr/bin/security set-keychain-settings -lut 21600 "$KEYCHAIN"
/usr/bin/security unlock-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN"

printf '%s' "$MACOS_CERTIFICATE" | /usr/bin/base64 --decode > "$TMP/cert.p12"
/usr/bin/security import "$TMP/cert.p12" -k "$KEYCHAIN" \
    -P "$MACOS_CERTIFICATE_PASSWORD" -T /usr/bin/codesign
/usr/bin/security set-key-partition-list -S apple-tool:,apple:,codesign: \
    -s -k "$KEYCHAIN_PASSWORD" "$KEYCHAIN"

# Keep the runner's existing keychains available so Xcode tools still work.
EXISTING="$(/usr/bin/security list-keychains -d user | /usr/bin/tr -d '"')"
KEYCHAINS=("$KEYCHAIN")
for kc in ${(f)EXISTING}; do
    [ -n "$kc" ] || continue
    KEYCHAINS+=("$kc")
done
/usr/bin/security list-keychains -d user -s "${KEYCHAINS[@]}"

IDENTITY="$(/usr/bin/security find-identity -v -p codesigning "$KEYCHAIN" \
    | /usr/bin/grep 'Developer ID Application' \
    | /usr/bin/head -1 \
    | /usr/bin/sed -E 's/.*"([^"]+)".*/\1/')"
[ -n "$IDENTITY" ] || { echo "No Developer ID Application identity found." >&2; exit 1; }
echo "Signing with: $IDENTITY"

/usr/bin/codesign --force --deep --sign "$IDENTITY" \
    --options runtime --timestamp --keychain "$KEYCHAIN" "$APP"
/usr/bin/codesign --verify --deep --strict --verbose=2 "$APP"

NOTARIZE_ZIP="$TMP/PhoneSide-notarize.zip"
/usr/bin/ditto -c -k --keepParent "$APP" "$NOTARIZE_ZIP"
/usr/bin/xcrun notarytool submit "$NOTARIZE_ZIP" \
    --apple-id "$APPLE_ID" \
    --password "$APPLE_APP_PASSWORD" \
    --team-id "$APPLE_TEAM_ID" \
    --wait
/usr/bin/xcrun stapler staple "$APP"
/usr/bin/xcrun stapler validate "$APP"

# Rebuild the download with the signed, stapled app inside.
PHONESIDE_SKIP_LAUNCHER_BUILD=1 /bin/zsh "$APP_DIR/scripts/make-release.sh"
echo "Signed and notarized release is ready."
