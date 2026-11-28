#!/bin/zsh
# Read or cycle the Mac's audio output without opening System Settings.
# Usage: audio-output.sh current | next
set -eu

mode="${1:-}"
case "$mode" in
    current|next) ;;
    *) echo "Usage: audio-output.sh current|next" >&2; exit 2 ;;
esac

SAS="$(command -v SwitchAudioSource 2>/dev/null || true)"
[ -n "$SAS" ] || SAS=/opt/homebrew/bin/SwitchAudioSource
if [ ! -x "$SAS" ]; then
    echo "SwitchAudioSource is missing. Install it with: brew install switchaudio-osx" >&2
    exit 1
fi

if [ "$mode" = "next" ]; then
    "$SAS" -t output -n 2>&1
    exit 0
fi

current="$("$SAS" -c -t output 2>/dev/null || "$SAS" -c 2>/dev/null || true)"
if [ -z "$current" ]; then
    echo "Could not read the current audio output." >&2
    exit 1
fi
echo "Current output: $current"
echo "Available outputs: $("$SAS" -a -t output 2>/dev/null | /usr/bin/tr '\n' ',' | /usr/bin/sed 's/,$//')"
