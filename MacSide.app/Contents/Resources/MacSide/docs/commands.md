# Commands

[← README](../README.md) · [All docs](README.md)

```bash
open MacSide.app                     # normal control center
python3 core/server.py               # manual: auto LAN IP, 47829
python3 core/server.py --port 47830  # manual: rescan QR
python3 core/server.py --host 127.0.0.1   # local testing only
python3 core/server.py --host 0.0.0.0     # all interfaces; trusted LAN; warning
python3 core/server.py --new-token        # rotate token, then start
python3 core/server.py --print-token      # explicit token print, then exit; startup hides it
python3 core/server.py --token <TOKEN>    # testing only; history risk
python3 core/server.py --allow-ip <IP>[,<IP>]   # repeatable; IPv4
MACSIDE_TOKEN=<TOKEN> python3 core/server.py
zsh scripts/launch.sh --port 47830   # passes args to core/server.py
zsh scripts/launch.sh                # update+permissions+server
zsh scripts/app-server.sh --port 47830    # bundled runtime with app state dir
zsh scripts/app-update.sh check      # app update check (JSON)
zsh scripts/app-update.sh install    # stage app/runtime update
zsh scripts/update.sh                # manual legacy update
zsh scripts/request-permissions.sh   # prompts
zsh scripts/build-app.sh            # build universal app + bundled runtime
zsh scripts/make-release.sh [out.zip]
/usr/sbin/ipconfig getifaddr en0     # example; interface may differ
```

Helpers in `scripts/`: `app-server.sh`, `app-swap.sh`, `app-update.sh`,
`audio-output.sh`, `force-note.sh`, `lan-ip.sh`, `media-control.sh`,
`notify-mac.sh`, `open-terminal.sh`, `ping-mac.sh`, `privacy-mode.sh`,
`screenshot.sh`, `set-clipboard.sh`, `space.sh`, `toggle-bluetooth.sh`,
`toggle-wifi.sh`, `unlock.sh`, `launch.sh`, `update.sh`,
`request-permissions.sh`. No arbitrary script path from phone. The release ZIP
includes these helpers; `build-app.sh`, `make-icon.py`, `make-release.sh`, and
`sign-and-notarize.sh` are repo-only build tools.
