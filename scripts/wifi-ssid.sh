#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Print the connected Wi-Fi network name, or nothing when Wi-Fi is off.
# Used by MacSide.app to recognize marked "safe" networks.
set -u

NETWORKSETUP=/usr/sbin/networksetup
DEVICE="$($NETWORKSETUP -listallhardwareports 2>/dev/null | /usr/bin/awk '/Hardware Port: Wi-Fi/{getline; print $2}')"
if [ -z "$DEVICE" ]; then
    printf '\n'
    exit 0
fi

OUTPUT="$($NETWORKSETUP -getairportnetwork "$DEVICE" 2>/dev/null)"
SSID=""
case "$OUTPUT" in
    "Current Wi-Fi Network: "*)
        SSID="${OUTPUT#Current Wi-Fi Network: }"
        ;;
esac

# `networksetup` reports "not associated" and `system_profiler` stopped
# printing `SSID:` lines on current macOS. The current SSID is the first
# indented key under "Current Network Information:" (a line ending in `:`),
# which macOS shows as `<redacted>` until Location Services is granted.
if [ -z "$SSID" ]; then
    SSID="$(/usr/sbin/system_profiler SPAirPortDataType 2>/dev/null | /usr/bin/awk '
        /Current Network Information:/ { in_network=1; next }
        /Other Local Wi-Fi Networks:/ { in_network=0 }
        in_network && /^[[:space:]]+[^[:space:]].*:[[:space:]]*$/ {
            name=$0
            sub(/^[[:space:]]*/, "", name)
            sub(/:[[:space:]]*$/, "", name)
            if (name != "<redacted>") {
                print name
                exit
            }
        }
    ')"
fi

AIRPORT=/System/Library/PrivateFrameworks/Apple80211.framework/Versions/Current/Resources/airport
if [ -z "$SSID" ] && [ -x "$AIRPORT" ]; then
    SSID="$("$AIRPORT" -I 2>/dev/null | /usr/bin/awk -F': ' '/ SSID/ { print $2; exit }')"
fi

# Trim accidental leading/trailing whitespace from profiler output.
SSID="${SSID#"${SSID%%[![:space:]]*}"}"
SSID="${SSID%"${SSID##*[![:space:]]}"}"

if [ -n "$SSID" ]; then
    printf '%s\n' "$SSID"
fi
