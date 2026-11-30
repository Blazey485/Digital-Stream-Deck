# Quick start

[← README](../README.md) · [All docs](README.md)

## Requirements

- macOS 11+, Python 3.9+ (`/usr/bin/python3` is fine), `/usr/bin/openssl`,
  `/bin/zsh`. The app finds Python and can install it with Homebrew if needed.
- Phone on the same trusted LAN, modern browser.
- `MacSide.app` is a normal menu bar app with an optional full window. It
  starts/stops the bundled server, shows the QR and setup URL, manages devices,
  reveals/copies the token, checks for updates, and installs optional helpers.
  No Rex or QR utility is needed for the normal setup.
- Optional Homebrew helpers: `blueutil`, `switchaudio-osx`, `qrencode`. Use the
  app's **Helpers** tab, `./Brewfile`, or `install-helpers.command`. The manual
  `scripts/launch.sh` path still installs them automatically when Homebrew is
  present.

```bash
cd MacSide
zsh scripts/launch.sh   # auto-installs Python/helpers, then starts the server
# or: python3 core/server.py
```

## Download (macOS)

> [!IMPORTANT]
> **Recommended:** download [**MacSide.dmg**](https://github.com/Blazey485/MacSide/releases/latest/download/MacSide.dmg), open it, drag **MacSide.app** to **Applications**, then open **MacSide**. The DMG contains only the app (plus the Applications shortcut) — no extra folders to manage.

**One-line Terminal install (single app):**

```bash
curl -fsSL 'https://github.com/Blazey485/MacSide/releases/latest/download/MacSide.dmg' -o MacSide.dmg && open MacSide.dmg
```

After the DMG opens, drag **MacSide.app** to **Applications** and launch it from there. `curl -fsSL` verifies HTTPS certificates and avoids browser quarantine flags.

**Scriptable ZIP (optional):** if you want the full source/runtime layout in a folder, use [MacSide.zip](https://github.com/Blazey485/MacSide/releases/latest/download/MacSide.zip). It contains `MacSide.app` with the complete runtime bundled at `MacSide.app/Contents/Resources/MacSide/`, plus docs and command wrappers at the top level. No Git history, no `.state/`.

Releases are published as unsigned community builds (no Apple Developer account required). Downloading with `curl` avoids browser quarantine. If macOS blocks the app after a browser download, run `xattr -dr com.apple.quarantine /Applications/MacSide.app` once, or right-click MacSide.app → Open → Open. Automatic in-app updates still verify signed/notarized releases when `MACSIDE_TEAM_ID` is configured.

## Start

### Mac app control center

**`MacSide.app` is a normal menu bar app.** Double-click it, run
`open MacSide.app`, or use the one-line download above. There is no window or
Dock tile until you ask for one. Click the MacSide icon in the menu bar for
**Start/Stop**, a pending-device count with **Approve**, safe-network
**Forget/status** controls, the masked setup URL, and **Open MacSide**. The QR
code, **Reveal**, **Copy URL**, **Copy token**, **Mark current network safe**,
and auto-start live in the full control center, which has seven tabs (token
controls live in **Server**):

- **Server** — choose a port (default `47829`), press **Start**, and the bundled
  Python server starts. The QR code appears here; **Copy URL** or **Open** are
  also available. The visible server log redacts tokens, and the displayed
  setup URL hides the token until you press **Reveal**. **Copy URL** and
  **Copy token** ask for confirmation first. Press **Stop** when you are done.
- **Devices** — see trusted and pending devices, approve a pending phone, and
  remove/revoke access. Changes apply to the running server.
- **Token** controls live in the Server tab: **Reveal** shows the master token,
  **Copy token** copies it, and **Copy URL** copies the full phone link; both
  copy actions ask for confirmation.
- **Updates** — check GitHub for a newer release, install it, or turn on
  automatic checks when the app opens. Token and device approvals are preserved.
- **Helpers** — install the optional Homebrew addons from the bundled `Brewfile`
  or uninstall them. Results appear in an in-app notice; `install-helpers.command`
  is available separately.
- **Permissions** — request or re-check Screen Recording, Accessibility,
  Automation, Bluetooth, and Location Services; reset prompts; and open Privacy
  & Security.
- **Themes** — pick a preset card that recolors the whole Mac app window, and a
  separate starting card for phones that have never chosen one. The active card
  has an accent frame and check mark. Phones that already picked a color keep
  their saved choice.
- **Wi-Fi** — mark the networks you trust, including **Mark current network
  safe**, and turn on auto-start. MacSide checks the connected network every 10
  seconds and starts the server on a marked one. A manual **Stop** keeps it
  stopped until you leave and rejoin that network.

The menu bar popover can forget a saved safe network and show its status, but
**Mark current network safe** and the auto-start switch are in the Wi-Fi tab.
Only mark networks you trust: auto-start makes the phone panel reachable on that
LAN.

Closing the control center window does not quit MacSide — it stays in the menu
bar. Use **Quit MacSide** in the Mac app menu or **⌘Q** to quit and stop the
server.

The app keeps state in `~/Library/Application Support/MacSide/state`, outside
the app bundle. On first launch it imports only a legacy `.state/` folder from
inside its own bundled runtime
(`MacSide.app/Contents/Resources/MacSide/.state`), so older paired phones can
stay paired; it never reads tokens from parent folders. Do not change the port
while the server is running; a new IP/port needs a new URL and QR.

No Rex, separate terminal, or QR utility is needed for normal Mac-side setup.
Rex is only used by the optional **Run in Terminal** actions on the phone.

### Other terminals

The manual terminal path still works if you prefer it:

```bash
cd /path/to/MacSide
zsh scripts/launch.sh --port 47830   # update check, permissions, then server
# or: python3 core/server.py --port 47830
```

`scripts/launch.sh` `cd`s to the app dir, runs `scripts/update.sh`, starts
`scripts/request-permissions.sh` in the background, then `exec`s
`core/server.py`. `core/panel.html`, `core/panel.css`, and `core/panel.js` are
read on every request. Only one process can bind the chosen port; stop the other
server or use a different port. A terminal launch prints the same URL/QR info
that the app shows in its window.

## Connect phone

1. Phone joins same trusted Wi-Fi/LAN.
2. In the MacSide app **Server** tab, scan the QR code in the window or copy the
   setup URL: `http://<MAC-LAN-IP>:47829/#t=<TOKEN>`. The token lives in the URL
   fragment; the app masks it until you press **Reveal**.
3. No external QR utility is required. The app generates the QR natively; a
   terminal launch also writes `.state/panel-qr.png` when `qrencode` is present.
   Only `#t=<TOKEN>` works now; the old `?t=<TOKEN>` link is no longer accepted.
   Keep token/QR private.
4. First time: enter device name and **Request access**, then select the pending
   row in the app's **Devices** tab and press **Approve**.

### Home-screen shortcut

Open the URL in Safari on iPhone and tap **Share → Add to Home Screen** (on
Android Chrome, **⋮ → Install app / Add to Home screen**). Name it **MacSide**.
It opens full-screen like a normal app. The token is saved in that browser, so
the shortcut reconnects without rescanning the QR; if it lands on the lock
screen, reveal/copy the master token in the app's **Server** tab and paste it
once. Browsers only allow the optional offline service worker on HTTPS/localhost,
so on a plain-HTTP LAN address the shortcut still works without an offline cache.

The app shows URL, token, bind status, QR, and firewall notes; terminal launches
print the same details. Never commit `.state/` or the app state folder;
never share token/QR/devices.
