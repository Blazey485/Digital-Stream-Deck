#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Switch macOS Spaces using the built-in Mission Control shortcuts.
# Only fixed key names are accepted, so phone input can never choose a key.
set -u

case "${1:-}" in
    prev) KEY=123 ;;
    next) KEY=124 ;;
    *)
        echo "Unknown space action." >&2
        exit 2
        ;;
esac

/usr/bin/osascript -e "tell application \"System Events\" to key code $KEY using control down"
