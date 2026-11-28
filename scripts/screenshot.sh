#!/bin/zsh
# Save a screenshot on the Desktop and print its path back to the panel.
set -eu
path="$HOME/Desktop/PhoneSide-$(date +%Y%m%d-%H%M%S).png"
if ! /usr/sbin/screencapture -x "$path" >/dev/null 2>&1; then
    echo "Screen Recording permission is missing. Allow it in System Settings > Privacy & Security, then restart PhoneSide." >&2
    exit 1
fi
echo "$path"
