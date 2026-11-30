#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Toggle Mac Bluetooth power using blueutil.
set -u

BLUEUTIL=/opt/homebrew/bin/blueutil
[ -x "$BLUEUTIL" ] || BLUEUTIL="$(command -v blueutil 2>/dev/null || true)"

if [ -z "${BLUEUTIL:-}" ] || [ ! -x "$BLUEUTIL" ]; then
    echo "blueutil not found. Install it with: brew install blueutil" >&2
    exit 1
fi

STATE="$($BLUEUTIL --power 2>/dev/null)" || {
    echo "Could not read Bluetooth power state." >&2
    exit 1
}

if [ "$STATE" = "1" ]; then
    "$BLUEUTIL" --power 0
    echo "Bluetooth off."
else
    "$BLUEUTIL" --power 1
    echo "Bluetooth on."
fi
