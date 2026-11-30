#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Capture to a private staging file. The panel offers copy/save/share/delete
# after the capture, so nothing is written to the Desktop without a choice.
set -eu
app_dir="${0:A:h:h}"
state_dir="$app_dir/.state"
/bin/mkdir -p "$state_dir"
path="$state_dir/screenshot.png"
if ! /usr/sbin/screencapture -x "$path" >/dev/null 2>&1; then
    echo "Screen Recording permission is missing. Allow it in System Settings > Privacy & Security, then restart MacSide." >&2
    exit 1
fi
/bin/chmod 600 "$path"
echo "$path"
