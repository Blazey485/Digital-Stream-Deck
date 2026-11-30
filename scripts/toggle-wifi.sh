#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Toggle Mac Wi-Fi power.
#
# Turning Wi-Fi off can disconnect the phone panel if Wi-Fi is the only
# network path. If no wired interface has an address, the script turns Wi-Fi
# back on automatically after 45 seconds so the panel comes back.
set -u

NETWORKSETUP=/usr/sbin/networksetup

WIFI_DEV="$($NETWORKSETUP -listallhardwareports | /usr/bin/awk '/Hardware Port: Wi-Fi/{getline; print $2}')"
if [ -z "${WIFI_DEV:-}" ]; then
    echo "No Wi-Fi hardware found." >&2
    exit 1
fi

STATE_LINE="$($NETWORKSETUP -getairportpower "$WIFI_DEV" 2>/dev/null)" || {
    echo "Could not read Wi-Fi power state." >&2
    exit 1
}

case "$STATE_LINE" in
    *On) STATE=On ;;
    *Off) STATE=Off ;;
    *) echo "Unknown Wi-Fi state: $STATE_LINE" >&2; exit 1 ;;
esac

if [ "$STATE" = Off ]; then
    $NETWORKSETUP -setairportpower "$WIFI_DEV" on
    echo "Wi-Fi on."
    exit 0
fi

# Is any non-Wi-Fi interface up with an IPv4 address?
HAS_WIRED=0
for dev in $($NETWORKSETUP -listallhardwareports | /usr/bin/awk '/Device: /{print $2}'); do
    [ "$dev" = "$WIFI_DEV" ] && continue
    ip="$(/usr/sbin/ipconfig getifaddr "$dev" 2>/dev/null || true)"
    if [ -n "$ip" ]; then
        HAS_WIRED=1
        break
    fi
done

if [ "$HAS_WIRED" -eq 1 ]; then
    $NETWORKSETUP -setairportpower "$WIFI_DEV" off
    echo "Wi-Fi off (a wired connection is available)."
else
    # Delay the power-off so the panel can return its response first, then
    # restore power so the phone is not locked out.
    /usr/bin/nohup /bin/zsh -c "/bin/sleep 2; $NETWORKSETUP -setairportpower '$WIFI_DEV' off; /bin/sleep 45; $NETWORKSETUP -setairportpower '$WIFI_DEV' on" >/dev/null 2>&1 < /dev/null &!
    echo "Wi-Fi will turn off in 2 seconds. No wired fallback, so it will return in about 45 seconds."
fi
