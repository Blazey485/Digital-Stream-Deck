#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Show a phone note as a modal dialog. Dialogs are not notifications, so they
# still appear when Do Not Disturb/Focus is on. The message arrives as one argv
# item and is passed to AppleScript as argv, never as script source.
set -eu

[ "$#" -ge 1 ] || { echo "Usage: force-note.sh <message>" >&2; exit 2; }

message="${1:0:180}"
[ -n "$message" ] || message="(blank note)"

/usr/bin/osascript \
    -e 'on run argv' \
    -e 'display dialog (item 1 of argv) with title "MacSide note" buttons {"OK"} default button "OK" giving up after 10' \
    -e 'end run' \
    "$message" >/dev/null

echo "Showed the note as a dialog on the Mac."
