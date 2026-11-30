# Permissions

[← README](../README.md) · [All docs](README.md)

Grant to MacSide.app (or the terminal app running a manual server); macOS
permissions are per app. `scripts/request-permissions.sh` triggers prompts but
cannot grant them.
Denied → System Settings → Privacy & Security; restart when needed. No package
can replace permission. Allow local network/firewall.

Screen Recording for screenshots; Accessibility/Automation for System Events
for Lock/Unlock/brightness/Spaces/Sleep/Restart/Shut down/Empty trash/Eject/
Privacy/media; Automation target app; Finder trash/eject; Unlock locked Mac;
dark/light/Shortcuts target; `blueutil`+Bluetooth; `switchaudio-osx`; optional
`qrencode`. **Location Services** for MacSide.app is needed to read the current
Wi-Fi network name: without it macOS redacts the SSID and **Mark current network
safe** reports that Wi-Fi is not connected. Grant it in System Settings →
Privacy & Security → Location Services (the Permissions tab has a button).
Phone: same LAN, correct IP, server, firewall, no AP isolation/VPN;
`curl http://<MAC-LAN-IP>:47829/health`. `401` rescan/re-pair; `403`; `429`;
`404`; blank screenshot; ~45s Wi-Fi; port `lsof -nP -iTCP:47829 -sTCP:LISTEN`;
QR `.state/panel-qr.png`; offline restart; text-only clipboard.
