#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Bring the preferred terminal window forward.
# Preference order: Rex, kitty, Ghostty, iTerm, then macOS Terminal.
set -u

# Activate the first installed terminal app. No new session is created.
for app in Rex kitty Ghostty iTerm; do
    if /usr/bin/open -Ra "$app" >/dev/null 2>&1; then
        /usr/bin/open -a "$app"
        echo "Opened the $app window."
        exit 0
    fi
done

/usr/bin/open -a Terminal
echo "Opened Terminal (no Rex, kitty, Ghostty, or iTerm found)."
