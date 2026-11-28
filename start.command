#!/bin/zsh
# Double-click this file to start PhoneSide.
# It prefers the Rex launcher app; if that is missing, it falls back to Terminal.
cd "$(dirname "$0")" || exit 1

if [ -d "PhoneSide.app" ]; then
    /usr/bin/open "PhoneSide.app"

    # macOS always opens .command files in Terminal first. Hide that window
    # instead of closing it: closing a running shell is what caused the
    # "Are you sure you want to terminate the running process?" prompt.
    if [ "${TERM_PROGRAM:-}" = "Apple_Terminal" ]; then
        /usr/bin/osascript -e 'tell application "Terminal" to hide' >/dev/null 2>&1 &
        disown 2>/dev/null || true
    fi
    exit 0
fi

exec /bin/zsh scripts/launch.sh
