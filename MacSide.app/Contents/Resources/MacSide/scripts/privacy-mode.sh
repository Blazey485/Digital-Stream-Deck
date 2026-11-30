#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Mute audio, switch Bluetooth off, then lock the screen.
# Wi-Fi is deliberately left on so the phone panel stays reachable after unlocking.
set -u

muted=no
if /usr/bin/osascript -e 'set volume output muted true' >/dev/null 2>&1; then
    muted=yes
fi

bt=no
BLUEUTIL="$(command -v blueutil 2>/dev/null || true)"
if [ -z "$BLUEUTIL" ] && [ -x /opt/homebrew/bin/blueutil ]; then
    BLUEUTIL=/opt/homebrew/bin/blueutil
fi
if [ -n "$BLUEUTIL" ] && "$BLUEUTIL" -p 0 >/dev/null 2>&1; then
    bt=yes
fi

/usr/bin/osascript \
    -e 'tell application "System Events" to keystroke "q" using {control down, command down}' \
    >/dev/null 2>&1 || true

echo "Audio muted: $muted. Bluetooth off: $bt. Screen lock sent."
