#!/bin/zsh
# Double-click this file to start PhoneSide.
# It prefers the Rex launcher app; if that is missing, it falls back to Terminal.
cd "$(dirname "$0")" || exit 1

if [ -d "PhoneSide.app" ]; then
    open "PhoneSide.app"
    # .command files always open Terminal first. Hand off to Rex, then close
    # only the Terminal window that ran this script.
    if [ "${TERM_PROGRAM:-}" = "Apple_Terminal" ]; then
        TTY_NAME="$(tty 2>/dev/null || true)"
        if [ -n "$TTY_NAME" ]; then
            /usr/bin/osascript -e "tell application \"Terminal\" to close (every window whose tty is \"$TTY_NAME\")" >/dev/null 2>&1 || true
        fi
    fi
    exit 0
fi

exec /bin/zsh scripts/launch.sh
