#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Trigger the macOS permission prompts that MacSide buttons need.
#
# macOS does not let a script grant permissions. It can only cause the system
# to show its prompt, and the user must click Allow. This runs inside the same
# terminal session as the server so prompts are attributed to the right app.
set -u

echo "MacSide permission check"
echo "--------------------------"

# Screen Recording: used by the screenshot button.
TMP_SHOT="$(/usr/bin/mktemp /tmp/macside-perm.XXXXXX.png 2>/dev/null || true)"
if [ -n "$TMP_SHOT" ] && /usr/sbin/screencapture -x -R0,0,1,1 "$TMP_SHOT" >/dev/null 2>&1; then
    echo "Screen Recording: granted"
else
    echo "Screen Recording: approve the prompt, or enable it in System Settings"
fi
[ -n "$TMP_SHOT" ] && /bin/rm -f "$TMP_SHOT"

# Accessibility + Automation for System Events: used by lock, brightness,
# dark-mode, sleep, and shortcuts. Automation does not imply Accessibility.
if /usr/bin/osascript -e 'tell application "System Events" to get name of first application process' >/dev/null 2>&1; then
    echo "Automation / System Events: granted"
else
    echo "Automation / System Events: approve the prompt, or enable it in System Settings"
fi
if /usr/bin/osascript -e 'tell application "System Events" to return UI elements enabled' 2>/dev/null | /usr/bin/grep -qi true; then
    echo "Accessibility: granted"
else
    echo "Accessibility: approve the prompt, or enable it in System Settings > Privacy & Security"
fi

# Bluetooth: used by the Bluetooth toggle button.
BLUEUTIL=/opt/homebrew/bin/blueutil
[ -x "$BLUEUTIL" ] || BLUEUTIL="$(command -v blueutil 2>/dev/null || true)"
if [ -n "${BLUEUTIL:-}" ] && [ -x "$BLUEUTIL" ]; then
    if "$BLUEUTIL" --power >/dev/null 2>&1; then
        echo "Bluetooth: granted"
    else
        echo "Bluetooth: approve the prompt, or enable it in System Settings"
    fi
else
    echo "Bluetooth: blueutil not installed (brew install blueutil)"
fi

echo "--------------------------"
echo "If a popup appeared, click Allow. If you already clicked Don't Allow,"
echo "macOS will not ask again; enable it in System Settings > Privacy & Security."
