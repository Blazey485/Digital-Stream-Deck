#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Print the first LAN IPv4 address, preferring the usual Wi-Fi interfaces.
for iface in en0 en1 en2 en3; do
    ip="$(/usr/sbin/ipconfig getifaddr "$iface" 2>/dev/null || true)"
    if [ -n "$ip" ]; then
        echo "$ip"
        exit 0
    fi
done
echo "No LAN IP found." >&2
exit 1
