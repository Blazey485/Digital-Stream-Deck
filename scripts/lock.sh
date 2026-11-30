#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Lock the Mac immediately. Prefer the native screen-saver/lock entry point
# instead of depending on AppleScript keystroke timing.
set -u

SCREEN_SAVER=/System/Library/CoreServices/ScreenSaverEngine.app/Contents/MacOS/ScreenSaverEngine
if [ -x "$SCREEN_SAVER" ]; then
    "$SCREEN_SAVER" >/dev/null 2>&1 &
    /bin/sleep 0.2
fi

# Also send the normal keyboard shortcut as a fallback. Requires Accessibility
# + Automation permission for System Events (see request-permissions.sh).
/usr/bin/osascript -e 'tell application "System Events" to keystroke "q" using {command down, control down}' >/dev/null 2>&1 || true

exit 0
