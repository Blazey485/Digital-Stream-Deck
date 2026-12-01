#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Double-click this file to start MacSide.
# It prefers the Rex launcher app; if that is missing, it falls back to Terminal.
cd "$(dirname "$0")" || exit 1

if [ -d "MacSide.app" ]; then
    # Open the app before the slower setup steps so it appears immediately.
    # The steps below keep running in this same script on purpose: they must
    # not be backgrounded, because exiting this shell would SIGHUP them.
    /usr/bin/open "MacSide.app"

    # macOS always opens .command files in Terminal first. Hide that window
    # instead of closing it: closing a running shell is what caused the
    # "Are you sure you want to terminate the running process?" prompt.
    if [ "${TERM_PROGRAM:-}" = "Apple_Terminal" ]; then
        # Hide synchronously: a background osascript is still a running child
        # when the shell exits, which is what triggers Terminal's prompt.
        /usr/bin/osascript -e 'tell application "Terminal" to hide' >/dev/null 2>&1 || true
    fi
fi

# The server needs Python 3.9+. Install it with Homebrew if it is missing.
. ./scripts/ensure-python.sh || exit 1

# Install the optional helpers from Brewfile when Homebrew is available.
/bin/zsh ./scripts/install-helpers.sh || true

if [ -d "MacSide.app" ]; then
    exit 0
fi

# No app bundle: fall back to starting the server from Terminal. Python is
# already in place above, so the server can start right away.
exec /bin/zsh scripts/launch.sh
