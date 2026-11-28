#!/bin/zsh
# Start PhoneSide in Rex; without Rex, fall back to Ghostty, kitty, iTerm, Terminal.
set -u

APP_DIR="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$APP_DIR" || exit 1

PORT="${PHONESIDE_PORT:-47829}"

REX_BIN="$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
if [ ! -x "$REX_BIN" ]; then
    REX_BIN="$(command -v rex || true)"
fi

has_app() {
    /usr/bin/open -Ra "$1" >/dev/null 2>&1
}

shell_quote() {
    print -rn -- ${(q)1}
}

# No-Rex fallback order: Ghostty -> kitty -> iTerm -> Terminal.app.
fallback_terminal() {
    local command
    command="/bin/zsh $(shell_quote "$APP_DIR/scripts/launch.sh")"

    if has_app Ghostty; then
        /usr/bin/open -na Ghostty --args --working-directory="$APP_DIR" \
            -e /bin/zsh "$APP_DIR/scripts/launch.sh" >/dev/null 2>&1 && return 0
    fi

    if has_app kitty; then
        /usr/bin/open -na kitty --args -d "$APP_DIR" \
            /bin/zsh "$APP_DIR/scripts/launch.sh" >/dev/null 2>&1 && return 0
    fi

    if has_app iTerm; then
        /usr/bin/open -a iTerm >/dev/null 2>&1 || true
        /usr/bin/osascript \
            -e 'on run argv' \
            -e 'tell application "iTerm" to activate' \
            -e 'tell application "iTerm" to create window with default profile command (item 1 of argv)' \
            -e 'end run' \
            "$command" >/dev/null 2>&1 && return 0
    fi

    # Terminal.app ships with macOS, so this is the last-resort fallback.
    /usr/bin/open -a Terminal >/dev/null 2>&1 || true
    /usr/bin/osascript \
        -e 'on run argv' \
        -e 'tell application "Terminal" to activate' \
        -e 'tell application "Terminal" to do script (item 1 of argv)' \
        -e 'end run' \
        "$command" >/dev/null 2>&1 && return 0

    return 1
}

if [ -z "$REX_BIN" ] || [ ! -x "$REX_BIN" ]; then
    if fallback_terminal; then
        exit 0
    fi
    /usr/bin/osascript -e 'display alert "No terminal found" message "Open a terminal app, then try again." giving up after 12' >/dev/null 2>&1 || true
    exit 1
fi

alert() {
    /usr/bin/osascript -e "display alert \"$1\" message \"$2\" giving up after 12" >/dev/null 2>&1 || true
}

# Split Rex's pretty JSON into one object per line. Avoid Python here:
# /usr/bin/python3 is an xcrun shim that fails when Finder launches this app.
json_objects() {
    /usr/bin/tr -d '\n' | /usr/bin/sed 's/},[[:space:]]*{/}\
{/g'
}

# Bring Rex forward and wait until its app client is connected.
/usr/bin/open -a Rex >/dev/null 2>&1 || true
CLIENT_ID=""
for _ in $(seq 1 40); do
    CLIENT_ID="$("$REX_BIN" client ls --json 2>/dev/null | json_objects \
        | /usr/bin/grep '"kind": "app"' \
        | /usr/bin/grep '"connection_state": "connected"' \
        | /usr/bin/sed -n 's/.*"client_id": "\([^"]*\)".*/\1/p' | /usr/bin/head -1)"
    [ -n "$CLIENT_ID" ] && break
    /bin/sleep 0.25
done
if [ -z "$CLIENT_ID" ]; then
    alert "Rex is not connected" "Open Rex once, then run start.command again."
    exit 1
fi

# Replace any old PhoneSide session so each launch prints a fresh QR and we
# never try to bind the port twice.
OLD_SESSIONS="$("$REX_BIN" ls --json 2>/dev/null | json_objects \
    | /usr/bin/grep '"label": "PhoneSide"' \
    | /usr/bin/sed -n 's/.*"session_id": "\([^"]*\)".*/\1/p')"
while IFS= read -r sid; do
    [ -n "$sid" ] || continue
    "$REX_BIN" kill "$sid" >/dev/null 2>&1 || true
done <<< "$OLD_SESSIONS"

for _ in $(seq 1 20); do
    /sbin/lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1 || break
    /bin/sleep 0.25
done
if /sbin/lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
    alert "Port $PORT is still in use" "Stop the other PhoneSide server, then try again."
    exit 1
fi

CREATED="$("$REX_BIN" new PhoneSide \
    -c "$APP_DIR" \
    --window PhoneSide \
    --keep-open \
    --json \
    -- /bin/zsh "$APP_DIR/scripts/launch.sh")" || {
    alert "Could not start PhoneSide" "Check Rex, then try start.command again."
    exit 1
}

SESSION_ID="$(printf '%s' "$CREATED" | /usr/bin/tr -d '\n' \
    | /usr/bin/sed -n 's/.*"session_id": "\([^"]*\)".*/\1/p')"
if [ -z "$SESSION_ID" ]; then
    alert "Could not start PhoneSide" "Rex created no session. Check Rex, then try again."
    exit 1
fi

# Wait until the QR has been printed before showing the session. The server
# binds to the LAN IP, not loopback, so probe the same address the phone uses.
LAN_IP="$(/usr/sbin/ipconfig getifaddr en0 2>/dev/null || /usr/sbin/ipconfig getifaddr en1 2>/dev/null || true)"
if [ -n "$LAN_IP" ]; then
    for _ in $(seq 1 40); do
        /usr/bin/curl -fsS "http://$LAN_IP:$PORT/health" >/dev/null 2>&1 && break
        /bin/sleep 0.25
    done
else
    /bin/sleep 2
fi

SELECTED=0
for _ in 1 2 3; do
    if "$REX_BIN" -C "$CLIENT_ID" do session.select "session_id=$SESSION_ID" >/dev/null 2>&1; then
        SELECTED=1
        break
    fi
    /bin/sleep 0.5
done

if [ "$SELECTED" -eq 0 ]; then
    alert "Turn on Rex Remote Control" "Rex Settings > General > Remote Control. Then run start.command again. PhoneSide is running in the PhoneSide session."
fi

/usr/bin/open -a Rex >/dev/null 2>&1 || true
exit 0
