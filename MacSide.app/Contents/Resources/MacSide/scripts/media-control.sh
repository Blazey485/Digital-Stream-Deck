#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Send one fixed media command to the music app that is running on the Mac.
# Commands are chosen by the whitelist in server.py, never by the phone.
set -u

command_name="${1:-}"
case "$command_name" in
    play_pause|next|previous) ;;
    *) echo "Unknown media command." >&2; exit 2 ;;
esac

app_is_running() {
    /usr/bin/osascript -e "tell application \"System Events\" to (name of processes) contains \"$1\"" 2>/dev/null | /usr/bin/grep -q '^true$'
}

app=""
for candidate in Spotify Music iTunes; do
    if app_is_running "$candidate"; then
        app="$candidate"
        break
    fi
done

if [ -n "$app" ]; then
    case "$command_name" in
        play_pause) script="tell application \"$app\" to playpause" ;;
        next)       script="tell application \"$app\" to next track" ;;
        previous)   script="tell application \"$app\" to previous track" ;;
    esac
    if ! /usr/bin/osascript -e "$script" >/dev/null 2>&1; then
        echo "Could not control $app. Allow Automation for System Events and $app." >&2
        exit 1
    fi
    state="$(/usr/bin/osascript -e "tell application \"$app\" to get player state" 2>/dev/null || true)"
    if [ -n "$state" ]; then
        echo "$app: $command_name sent. Player is $state."
    else
        echo "$app: $command_name sent."
    fi
    exit 0
fi

# No known player: fall back to the macOS media keys.
case "$command_name" in
    play_pause) code=16 ;;
    next)       code=17 ;;
    previous)   code=18 ;;
esac
if ! /usr/bin/osascript -e "tell application \"System Events\" to key code $code" >/dev/null 2>&1; then
    echo "No music app is running and the media key could not be sent." >&2
    exit 1
fi
echo "Media key sent: $command_name."
