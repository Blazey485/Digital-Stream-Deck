#!/bin/zsh
# Double-click this file to start PhoneSide.
# It prefers the Rex launcher app; if that is missing, it falls back to Terminal.
cd "$(dirname "$0")" || exit 1

if [ -d "PhoneSide.app" ]; then
    open "PhoneSide.app"
    exit 0
fi

exec /bin/zsh scripts/launch.sh
