#!/bin/zsh
# Show a short notification on the Mac. The phone text arrives as one argv
# item and is passed to AppleScript as argv, never as script source.
set -eu

[ "$#" -ge 1 ] || { echo "Usage: notify-mac.sh <message>" >&2; exit 2; }

message="${1:0:180}"
[ -n "$message" ] || message="(blank note)"

exec /usr/bin/osascript \
    -e 'on run argv' \
    -e 'display notification (item 1 of argv) with title "PhoneSide note"' \
    -e 'end run' \
    "$message"
