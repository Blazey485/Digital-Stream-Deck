#!/bin/zsh
# Native-app update helper. Checks GitHub for a newer MacSide release and can
# install it by replacing only the bundled runtime files, preserving state.
set -u

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
REPO_API="${MACSIDE_UPDATE_API:-https://api.github.com/repos/Blazey485/MacSide/releases/latest}"
RELEASE_URL="${MACSIDE_RELEASE_URL:-https://github.com/Blazey485/MacSide/releases/latest/download/MacSide.zip}"
MODE="${1:-check}"

# In the installed app, APP_DIR is Contents/Resources/MacSide. When run from a
# checkout, target that checkout's bundled app instead of the repo root.
case "$APP_DIR" in
    */Contents/Resources/MacSide)
        BUNDLE_ROOT="${APP_DIR}/../.."
        RUNTIME_DIR="$APP_DIR"
        ;;
    *)
        BUNDLE_ROOT="$APP_DIR/MacSide.app/Contents"
        RUNTIME_DIR="$BUNDLE_ROOT/Resources/MacSide"
        ;;
esac
VERSION_PLIST="${BUNDLE_ROOT}/Info.plist"
STATE_DIR="${MACSIDE_STATE_DIR:-${HOME}/Library/Application Support/MacSide/state}"

PY="$(/usr/bin/python3)"
if ! "$PY" -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 9) else 1)' >/dev/null 2>&1; then
    . "$RUNTIME_DIR/scripts/ensure-python.sh" || exit 1
    PY="${MACSIDE_PYTHON:-/usr/bin/python3}"
fi

version_from_plist() {
    "$PY" - "$1" <<'PY'
import plistlib
import sys
try:
    with open(sys.argv[1], "rb") as handle:
        value = plistlib.load(handle).get("CFBundleShortVersionString", "0")
    print(str(value))
except Exception:
    print("0")
PY
}

version_key() {
    "$PY" - "$1" <<'PY'
import re
import sys
parts = [int(x) for x in re.findall(r"\d+", sys.argv[1])]
while len(parts) < 3:
    parts.append(0)
print("%06d%06d%06d" % tuple(parts[:3]))
PY
}

CURRENT="$(version_from_plist "$VERSION_PLIST")"
CURRENT_KEY="$(version_key "$CURRENT")"

TMP="$(/usr/bin/mktemp -d /tmp/macside-app-update.XXXXXX)" || exit 1
trap '/bin/rm -rf "$TMP"' EXIT

LATEST_JSON="$TMP/latest.json"
if ! /usr/bin/curl -fsSL --connect-timeout 5 --max-time 20 \
    "$REPO_API?t=$(/bin/date +%s)" -o "$LATEST_JSON" >/dev/null 2>&1; then
    print -r -- '{"ok":false,"message":"Could not reach GitHub. Check your internet connection."}'
    exit 0
fi

LATEST="$("$PY" - "$LATEST_JSON" <<'PY'
import json
import sys
try:
    with open(sys.argv[1], encoding="utf-8") as handle:
        data = json.load(handle)
    print(str(data.get("tag_name") or data.get("name") or "").lstrip("v"))
except Exception:
    print("")
PY
)"
if [ -z "$LATEST" ]; then
    print -r -- '{"ok":false,"message":"GitHub did not return a version."}'
    exit 0
fi
LATEST_KEY="$(version_key "$LATEST")"
if [ "$LATEST_KEY" -gt "$CURRENT_KEY" ]; then
    HAS_UPDATE=1
else
    HAS_UPDATE=0
fi

if [ "$MODE" = "check" ]; then
    "$PY" - "$CURRENT" "$LATEST" "$HAS_UPDATE" <<'PY'
import json
import sys
current, latest, available = sys.argv[1:4]
print(json.dumps({
    "ok": True,
    "current": current,
    "latest": latest,
    "available": available == "1",
    "message": ("Version %s is available." % latest) if available == "1" else "MacSide is up to date.",
}))
PY
    exit 0
fi

if [ "$MODE" != "install" ]; then
    print -r -- '{"ok":false,"message":"Unknown update mode."}'
    exit 1
fi

if [ "$HAS_UPDATE" -ne 1 ]; then
    print -r -- '{"ok":true,"available":false,"message":"MacSide is already up to date."}'
    exit 0
fi

if ! /usr/bin/curl -fsSL --connect-timeout 5 --max-time 120 \
    "$RELEASE_URL?t=$(/bin/date +%s)" -o "$TMP/MacSide.zip" >/dev/null 2>&1; then
    print -r -- '{"ok":false,"message":"Could not download the update."}'
    exit 0
fi
if ! /usr/bin/unzip -q "$TMP/MacSide.zip" -d "$TMP/unpacked" >/dev/null 2>&1; then
    print -r -- '{"ok":false,"message":"The downloaded update was not a valid ZIP."}'
    exit 0
fi

SRC="$TMP/unpacked/MacSide"
if [ ! -d "$SRC" ]; then
    SRC="$(/usr/bin/find "$TMP/unpacked" -maxdepth 3 -type d -name MacSide -print 2>/dev/null | /usr/bin/head -1)"
fi
if [ ! -f "$SRC/core/server.py" ] || [ ! -d "$SRC/scripts" ]; then
    print -r -- '{"ok":false,"message":"The update package is missing MacSide runtime files."}'
    exit 0
fi

/bin/mkdir -p "$STATE_DIR/backups" "$STATE_DIR/update"
BACKUP="$STATE_DIR/backups/runtime-before-$CURRENT-$(/bin/date +%Y%m%d%H%M%S)"
/bin/rm -rf "$BACKUP"
/usr/bin/ditto "$RUNTIME_DIR" "$BACKUP" >/dev/null 2>&1 || true

# Replace runtime files first; the running native app keeps executing from its
# own bundle until the next launch, so nothing is swapped underneath it.
/usr/bin/find "$RUNTIME_DIR" -mindepth 1 -maxdepth 1 ! -name MacSide.app -exec /bin/rm -rf {} + 2>/dev/null || true
/usr/bin/ditto "$SRC/core" "$RUNTIME_DIR/core" >/dev/null
/usr/bin/ditto "$SRC/scripts" "$RUNTIME_DIR/scripts" >/dev/null
for name in README.md TLDR.md INSTALL.txt Brewfile LICENSE install-helpers.command start.command update.command; do
    if [ -e "$SRC/$name" ]; then
        /bin/cp -p "$SRC/$name" "$RUNTIME_DIR/$name"
    fi
done
/bin/chmod +x "$RUNTIME_DIR/Brewfile" "$RUNTIME_DIR"/*.command "$RUNTIME_DIR"/scripts/*.sh 2>/dev/null || true

# Stage the full native app too. On next launch MacSide swaps the bundle, so
# the app shell itself updates as well as the bundled runtime.
if [ -d "$SRC/MacSide.app" ]; then
    STAGED="$STATE_DIR/update/MacSide-new.app"
    /bin/rm -rf "$STAGED"
    /usr/bin/ditto "$SRC/MacSide.app" "$STAGED" >/dev/null 2>&1 || true
    "$PY" - "$STAGED" "$LATEST" > "$STATE_DIR/update/app-update.json" <<'PY'
import json
import sys
print(json.dumps({"bundle": sys.argv[1], "version": sys.argv[2], "needs_restart": True}))
PY
fi

"$PY" - "$LATEST" > "$STATE_DIR/update/installed.json" <<'PY'
import json
import sys
print(json.dumps({"ok": True, "available": True, "version": sys.argv[1], "needs_restart": True}))
PY
/bin/cat "$STATE_DIR/update/installed.json"
