#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Play a short sound and show a notification so you can find the Mac.
# Fixed sound only; no input from the phone and no shell command from the phone.
set -eu

SOUND=/System/Library/Sounds/Ping.aiff
[ -f "$SOUND" ] || SOUND=/System/Library/Sounds/Glass.aiff

if [ -x /usr/bin/afplay ] && [ -f "$SOUND" ]; then
    /usr/bin/afplay "$SOUND" || true
    /usr/bin/afplay "$SOUND" || true
    /usr/bin/afplay "$SOUND" || true
fi

/usr/bin/osascript \
    -e 'display notification "Your phone is pinging this Mac." with title "MacSide"' \
    >/dev/null 2>&1 || true

echo "Played a sound and showed a notification on the Mac."
