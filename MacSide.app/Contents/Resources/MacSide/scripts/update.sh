#!/bin/zsh
# Update MacSide from GitHub. Works for git checkouts and release ZIP installs.
# Safe by design: skips local edits, offline machines and broken downloads.
set -u

RELEASE_URL="${MACSIDE_RELEASE_URL:-https://github.com/Blazey485/MacSide/releases/latest/download/MacSide.zip}"

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$APP_DIR" || exit 0

# --apply SOURCE DEST [ETAG] is run from a freshly unpacked release, so this
# script can replace itself without being edited while it is executing.
if [ "${1:-}" = "--apply" ]; then
    SRC="${2:-}"
    DST="${3:-}"
    ETAG="${4:-}"
    [ -d "$SRC" ] && [ -d "$DST" ] || exit 0

    /bin/mkdir -p "$DST/core"
    for name in server.py panel.html panel.css panel.js Logo.png manifest.webmanifest sw.js LICENSE; do
        [ -f "$SRC/core/$name" ] && /bin/cp "$SRC/core/$name" "$DST/core/$name"
    done
    for name in README.md TLDR.md INSTALL.txt Brewfile install-helpers.command; do
        [ -f "$SRC/$name" ] && /bin/cp -p "$SRC/$name" "$DST/$name"
    done
    # Older releases kept docs and the Brewfile in core/. Clean up on upgrade.
    /bin/rm -f "$DST/core/README.md" "$DST/core/TLDR.md" "$DST/core/INSTALL.txt" \
        "$DST/core/Brewfile"
    /bin/cp "$SRC/start.command" "$SRC/update.command" "$DST/"
    if [ -d "$SRC/MacSide.app" ]; then
        # ditto preserves the code signature and notarization ticket.
        /usr/bin/ditto "$SRC/MacSide.app" "$DST/MacSide.app"
    fi
    /bin/mkdir -p "$DST/scripts"
    for file in "$SRC"/scripts/*(.N); do
        /bin/cp "$file" "$DST/scripts/${file:t}"
    done
    if [ -n "$ETAG" ]; then
        /bin/mkdir -p "$DST/.state"
        printf '%s\n' "$ETAG" > "$DST/.state/release-etag"
    fi
    echo "MacSide updated from release ZIP."
    exit 0
fi

GIT_BIN=/usr/bin/git
if [ ! -x "$GIT_BIN" ] || ! "$GIT_BIN" --version >/dev/null 2>&1; then
    GIT_BIN="$(command -v git 2>/dev/null || true)"
fi

if [ -n "$GIT_BIN" ] && "$GIT_BIN" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    # README tells people to edit server.py. Never overwrite those edits.
    if [ -n "$("$GIT_BIN" status --porcelain 2>/dev/null)" ]; then
        echo "MacSide update skipped: local changes in this folder."
        exit 0
    fi

    BEFORE="$("$GIT_BIN" rev-parse HEAD 2>/dev/null || true)"
    [ -n "$BEFORE" ] || exit 0

    UPSTREAM="$("$GIT_BIN" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true)"
    if [ -n "$UPSTREAM" ]; then
        GIT_TERMINAL_PROMPT=0 "$GIT_BIN" -c http.lowSpeedLimit=1000 \
            -c http.lowSpeedTime=5 pull --ff-only --quiet >/dev/null 2>&1 || {
            echo "MacSide update skipped: could not reach GitHub."
            exit 0
        }
    else
        BRANCH="$("$GIT_BIN" symbolic-ref --short HEAD 2>/dev/null || true)"
        [ -n "$BRANCH" ] || exit 0
        GIT_TERMINAL_PROMPT=0 "$GIT_BIN" -c http.lowSpeedLimit=1000 \
            -c http.lowSpeedTime=5 pull --ff-only --quiet origin "$BRANCH" >/dev/null 2>&1 || {
            echo "MacSide update skipped: no upstream or could not reach GitHub."
            exit 0
        }
    fi

    AFTER="$("$GIT_BIN" rev-parse HEAD 2>/dev/null || true)"
    if [ -n "$AFTER" ] && [ "$AFTER" != "$BEFORE" ]; then
        echo "MacSide updated: $("$GIT_BIN" log -1 --format='%h %s')"
    fi
    exit 0
fi

# No Git history: this came from a release ZIP. Check the asset's ETag first
# so an unchanged release does not re-download on every launch.
TMP="$(/usr/bin/mktemp -d /tmp/macside-update.XXXXXX 2>/dev/null || true)"
[ -n "$TMP" ] || exit 0
trap '/bin/rm -rf "$TMP"' EXIT

ETAG="$(/usr/bin/curl -fsSLI --connect-timeout 5 --max-time 15 "$RELEASE_URL" 2>/dev/null \
    | /usr/bin/awk 'tolower($1) == "etag:" { gsub(/\r/, ""); print $2 }' \
    | /usr/bin/tail -1)"
SAVED=""
[ -f "$APP_DIR/.state/release-etag" ] && SAVED="$(/bin/cat "$APP_DIR/.state/release-etag")"
if [ -n "$ETAG" ] && [ "$ETAG" = "$SAVED" ]; then
    exit 0
fi

if ! /usr/bin/curl -fsSL --connect-timeout 5 --max-time 60 \
    "$RELEASE_URL" -o "$TMP/MacSide.zip" >/dev/null 2>&1; then
    echo "MacSide update skipped: could not reach GitHub."
    exit 0
fi

if ! /usr/bin/unzip -q "$TMP/MacSide.zip" -d "$TMP" >/dev/null 2>&1; then
    echo "MacSide update skipped: bad download."
    exit 0
fi

SRC="$TMP/MacSide"
[ -d "$SRC" ] || exit 0
exec /bin/zsh "$SRC/scripts/update.sh" --apply "$SRC" "$APP_DIR" "$ETAG"
