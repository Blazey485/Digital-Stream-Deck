#!/bin/zsh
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
case "$OUTPUT" in
    "Current Wi-Fi Network: "*)
        printf '%s\n' "${OUTPUT#Current Wi-Fi Network: }"
        ;;
    *)
        printf '\n'
        ;;
esac
