#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Read, list, or switch the Mac's audio output without opening System Settings.
# Usage: audio-output.sh current | current-name | next | list | set <exact-name>
set -eu

mode="${1:-}"
case "$mode" in
    current|current-name|next|list) ;;
    set) [ "$#" -ge 2 ] || { echo "Usage: audio-output.sh set <exact-name>" >&2; exit 2; } ;;
    *) echo "Usage: audio-output.sh current|current-name|next|list|set" >&2; exit 2 ;;
esac

SAS="$(command -v SwitchAudioSource 2>/dev/null || true)"
[ -n "$SAS" ] || SAS=/opt/homebrew/bin/SwitchAudioSource
if [ ! -x "$SAS" ]; then
    echo "SwitchAudioSource is missing. Install it with: brew install switchaudio-osx" >&2
    exit 1
fi

if [ "$mode" = list ]; then
    "$SAS" -a -t output 2>&1
    exit 0
fi

if [ "$mode" = current-name ]; then
    "$SAS" -c -t output 2>/dev/null || "$SAS" -c 2>/dev/null
    exit 0
fi

if [ "$mode" = next ]; then
    "$SAS" -t output -n 2>&1
    exit 0
fi

if [ "$mode" = set ]; then
    target="$2"
    if ! "$SAS" -a -t output 2>/dev/null | /usr/bin/grep -Fx -- "$target" >/dev/null; then
        echo "Unknown output: $target" >&2
        exit 2
    fi
    "$SAS" -t output -s "$target" 2>&1
    exit 0
fi

current="$("$SAS" -c -t output 2>/dev/null || "$SAS" -c 2>/dev/null || true)"
if [ -z "$current" ]; then
    echo "Could not read the current audio output." >&2
    exit 1
fi
echo "Current output: $current"
echo "Available outputs: $("$SAS" -a -t output 2>/dev/null | /usr/bin/tr '\n' ',' | /usr/bin/sed 's/,$//')"
