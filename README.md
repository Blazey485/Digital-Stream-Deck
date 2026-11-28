# PhoneSide

A local, whitelist-only control panel for macOS, controlled from a phone browser.

PhoneSide runs a small HTTP server on the Mac. A phone opens a web page with large
buttons, and each button runs one predefined action from a server-side whitelist:
open an app, open a URL, take a screenshot, read or write the clipboard, run a
Shortcut, run AppleScript, control volume or media, sleep the display, and more.

No phone app. No cloud service. No third-party Python packages.

**New here?** Start with the [TL;DR quickstart](TLDR.md).

## One-line download (macOS)

```bash
curl -fL https://github.com/Blazey485/Digital-Stream-Deck/releases/download/v1.0.7/PhoneSide.zip -o PhoneSide.zip && unzip -q PhoneSide.zip && cd PhoneSide && open PhoneSide.app
```

`curl` does not mark the download with macOS's quarantine flag, so this avoids
the "might be malware" Gatekeeper warning. A browser download can still be
quarantined; see [macOS security warning](#macos-security-warning) for the
one-time override.

---

## Contents

**Start here**

- [One-line download](#one-line-download-macos)
- [TL;DR quickstart](TLDR.md)
- [Why PhoneSide?](#why-phoneside)
- [Features](#features)
- [Requirements](#requirements)
  - [Install all dependencies](#install-all-dependencies)
- [Quick download](#quick-download)
- [macOS security warning](#macos-security-warning)
- [Quick start](#quick-start)
- [Updating PhoneSide](#updating-phoneside)
- [Phone setup](#phone-setup)
- [Pairing devices](#pairing-devices)

**Buttons**

- [Default buttons](#default-buttons)
- [Arrange buttons](#arrange-buttons)
- [Live status badges](#live-status-badges)
- [Button notes](#button-notes)
- [Filter buttons](#filter-buttons)
- [Theme presets](#theme-presets)
- [Screenshot options](#screenshot-options)
- [Adding your own apps](#adding-your-own-apps)
- [Configuration: buttons](#configuration-buttons)
  - [Open an app](#open-an-app)
  - [Open a URL](#open-a-url)
  - [Run a Shortcut](#run-a-shortcut)
  - [Ask for text](#ask-for-text)
  - [Run a script](#run-a-script)
  - [Placeholders](#placeholders)
  - [Change, move, or remove buttons](#change-move-or-remove-buttons)
  - [Validate the configuration](#validate-the-configuration)

**Security and access**

- [Security model](#security-model)
- [Optional IP allowlist](#optional-ip-allowlist)
- [macOS permissions](#macos-permissions)
  - [Permission popups on launch](#permission-popups-on-launch)
  - [Firewall](#firewall)

**Reference**

- [How it works](#how-it-works)
  - [HTTP endpoints](#http-endpoints)
- [CLI reference](#cli-reference)
  - [Find the Mac's LAN IP](#find-the-macs-lan-ip)
  - [QR code](#qr-code)
- [Project structure](#project-structure)
- [Troubleshooting](#troubleshooting)
  - [Phone cannot reach the Mac](#phone-cannot-reach-the-mac)
  - [HTTP status codes](#http-status-codes)
  - [Screenshot is blank](#screenshot-is-blank)
  - [Lock screen does nothing](#lock-screen-does-nothing)
  - [Bluetooth toggle fails](#bluetooth-toggle-fails)
  - [Status badges show Offline](#status-badges-show-offline)
  - [Audio output switching fails](#audio-output-switching-fails)
  - [Clipboard shows nothing](#clipboard-shows-nothing)
  - [Wi-Fi toggle disconnects the panel](#wi-fi-toggle-disconnects-the-panel)
  - [Port already in use](#port-already-in-use)
  - [QR code will not scan](#qr-code-will-not-scan)
- [Limitations](#limitations)
- [Contributing](#contributing)
- [License](#license)

---

## Why PhoneSide?

- Useful as a dedicated control panel for a phone, including devices with limited
  touch input.
- Works with a old phone
- Makes old phones useful
- The phone only needs a browser.
- All capabilities live in one `ACTIONS` dict, so the project is easy to audit.
- The server uses only the Python standard library.
- The UI is a single self-contained HTML file.

---

## Features

- Bearer-token authentication, encrypted in the browser so the token is not
  visible to passive Wi-Fi sniffers.
- One-time nonces stop captured requests from being replayed.
- LAN-only by default; binds to a private IPv4 address instead of `0.0.0.0`.
- Optional client IP allowlist.
- Rate limiting for wrong tokens.
- Origin checks and no CORS.
- Whitelist-only execution; no shell and no arbitrary command input.
- Large, responsive panel with tabs, pinned quick controls, and status feedback.
- Portrait-first layout with safe-area support for notched phones.
- Reorder, pin, and hide buttons from the phone; the layout is saved on the Mac.
- Live badges for volume, mute, battery, and reachability, updated every 3 seconds.
- Filter bar for finding a button across every tab without scrolling.
- Standard, OLED true-black, and high-contrast themes for the phone panel.
- Notes on every button explaining what it does before you tap Run.
- Switch macOS Spaces (previous / next / Mission Control) from the phone.
- Add your own script buttons by dropping files into `~/.phoneside/scripts`, or
  write and edit them directly on the phone with the **⌘** button.
- Read and write the Mac clipboard, plus media and audio-output controls.
- Screenshot capture with copy, save, send-to-phone, and delete choices.
- Optional QR code for easy phone setup.
- One `Brewfile` installs every optional helper with a single command.
- Zero Python dependencies.
- Fixed argv execution with `shell=False`.
- Phone input goes to stdin or a single argv item, never into a shell string.

---

## Requirements

- macOS.
- Python 3.9 or newer. The system `/usr/bin/python3` is sufficient.
- A phone on the same trusted LAN with a modern browser.
- Optional: Homebrew, for the bundled helper tools. Everything else uses
  built-in macOS commands.
- Optional: macOS Shortcuts for Shortcut actions.

No `pip` or `npm` install is required.

### Install all dependencies

The included `Brewfile` installs **every optional tool PhoneSide can use**.
From the PhoneSide folder, run:

```bash
brew bundle --file Brewfile
```

That single command installs:

| Tool | What it enables |
|---|---|
| `blueutil` | Bluetooth toggle and Privacy mode |
| `switchaudio-osx` | Next audio output and Audio output buttons |
| `qrencode` | QR code in the Terminal and the saved PNG |

Clipboard read/write uses `pbcopy` and `pbpaste`, which already ship with
macOS. Media keys, volume, brightness, screenshots, lock, Wi-Fi, dark mode,
sleep, and custom apps also need no package. If you skip the Brewfile, only
Bluetooth switching, audio-output switching, and QR code generation are
unavailable; the rest of the panel still works.

To check that everything is installed:

```bash
brew bundle check --file Brewfile
```

To add or remove a helper later, edit `Brewfile` and run `brew bundle` again.

---

## Quick download

If you only want to use PhoneSide, download **`PhoneSide.zip`** from the
[latest release](https://github.com/Blazey485/Digital-Stream-Deck/releases/latest/download/PhoneSide.zip)
and unzip it. It contains just the runtime files: `server.py`, `panel.html`,
`scripts/`, `PhoneSide.app`, `start.command`, `update.command`, `Brewfile`,
`LICENSE`, and these docs. There is no Git history and no `.state/` secrets.

Then, on macOS:

```bash
cd PhoneSide
brew bundle --file Brewfile   # optional: install every helper in one shot
```

Double-click `PhoneSide.app` (a fallback `start.command` is also included).
Release downloads update themselves from the newest ZIP; see
[Updating PhoneSide](#updating-phoneside).

Maintainers: push a `v*` tag and the release workflow builds a fresh ZIP and
attaches it to that GitHub Release.

---

## macOS security warning

A browser-downloaded ZIP is quarantined by macOS. Until a release is Developer
ID signed and notarized, Finder may say the app "can't be opened because it
might be malware." The [one-line curl download](#one-line-download-macos) at the
top of this README avoids the quarantine flag. There is no file you can add to
make the warning go away for browser downloads; only Apple's notarization
service can.

**Open it now (no Apple Developer account needed):**

1. Unzip the download.
2. Control-click (or right-click) `PhoneSide.app` and choose **Open**, then
   **Open** again in the confirmation dialog. Do the same for `start.command`
   if you use that instead.
3. Or clear the quarantine flag on the extracted folder once:

```bash
xattr -dr com.apple.quarantine /path/to/PhoneSide
```

Use the folder, not the ZIP. This only affects that copy on that Mac.

**Remove the warning for everyone (maintainers):**

Requires an Apple Developer Program membership and a **Developer ID
Application** certificate. Add these repository secrets:

| Secret | Value |
|---|---|
| `MACOS_CERTIFICATE` | Base64-encoded Developer ID Application `.p12` |
| `MACOS_CERTIFICATE_PASSWORD` | Password for that `.p12` |
| `APPLE_ID` | Apple ID used for notarization |
| `APPLE_APP_PASSWORD` | App-specific password (not the Apple ID password) |
| `APPLE_TEAM_ID` | Developer Team ID |

Future `v*` tags then sign and notarize `PhoneSide.app`, staple the ticket, and
rebuild the ZIP. Users can open those releases normally, with no warning.
`PhoneSide.app` uses a tiny universal compiled launcher so it can be notarized;
the shell logic lives in `Contents/Resources/PhoneSideLauncher.sh`.

---

## Quick start

```bash
git clone <your-repository-url> PhoneSide
cd PhoneSide
brew bundle --file Brewfile   # optional: install every helper in one shot
python3 server.py
```

Running the Brewfile installs all optional dependencies for every feature.
If you do not use Homebrew, skip it; the core panel needs no extra packages.

On macOS, double-click `PhoneSide.app` to launch the server in a Rex tab. That is
the normal path; `start.command` is only a fallback.

PhoneSide is developed and tested mainly with **Superlogical Rex** as the
terminal, but it is **not Rex-only**. `server.py` is a plain Python process and
runs the same way in iTerm, kitty, Ghostty, Terminal.app, or any other terminal.
Rex just gives the bundled launcher a convenient place to show the URL and QR
code. See [Use a different terminal](#use-a-different-terminal) below.

### What the launcher does

`PhoneSide.app` is a small compiled launcher, not the server. It has no window
of its own and runs a shell script that:

1. opens Rex and waits for a connected Rex client;
2. closes any old `PhoneSide` session and checks that port `47829` is free;
3. creates a fresh `PhoneSide` session in the project folder;
4. waits for `/health` on the LAN IP, then selects that session in Rex.

That session runs `scripts/launch.sh`, which checks for updates, asks for macOS
permissions in the background, and finally runs `python3 server.py`. A compiled
binary is used because `/usr/bin/python3` is an Xcode shim that fails when a
script is launched directly by Finder.

`start.command` matters only if `PhoneSide.app` is missing. When the app is
present, it just opens the app and hides the Terminal window that macOS always
creates for `.command` files — hiding instead of closing avoids the "terminate
the running process?" prompt. Without the app, it runs `scripts/launch.sh`
directly in Terminal: no Rex session, no automatic session selection, and the
window has to stay open. Prefer `PhoneSide.app`; with the app installed,
clicking `start.command` only adds a brief Terminal flash.

**Optional, one-time Rex setup:** in Rex, open **Settings > General > Remote
Control** and turn it on. This only changes what you see on the Mac: it lets the
launcher switch the Rex window to the new `PhoneSide` session, so the freshly
printed URL and QR code are right there. Remote Control is off by default in
Rex, and PhoneSide does **not** need it — the server, the phone connection, and
authentication all work without it. If you leave it off, use **Change Session…**
in Rex and pick **PhoneSide**, or simply run `python3 server.py` in any terminal
and read the URL there.

Each launch replaces the old PhoneSide session, so the QR code is printed fresh
and the port is never bound twice.

Rex sometimes opens the server in a new session instead of switching the one you
are looking at. If the QR is not on screen, use **Change Session…** in Rex and
pick **PhoneSide**. The server is still running; only the visible tab needs
switching.

### Use a different terminal

Nothing in the server depends on Rex. In any terminal, run:

```bash
cd /path/to/PhoneSide
zsh scripts/launch.sh   # update check, permission prompts, then server.py
# or just: python3 server.py
```

To open it straight into a specific terminal on macOS:

```bash
# iTerm2
osascript -e 'tell application "iTerm" to create window with default profile command "cd /path/to/PhoneSide && /bin/zsh scripts/launch.sh"'

# kitty
kitty -d /path/to/PhoneSide /bin/zsh -c 'zsh scripts/launch.sh; exec zsh'

# Ghostty
open -na /Applications/Ghostty.app --args --working-directory=/path/to/PhoneSide -e /bin/zsh -c 'zsh scripts/launch.sh; exec zsh'
```

Only one server can bind port `47829`, so stop the running one first (Ctrl+C in
its tab) or use another port:

```bash
python3 server.py --port 47830
```

A different port prints a different URL/QR — rescan it on the phone. You do not
need to uninstall Rex, disable it, or change any PhoneSide setting to use
another terminal.

The server prints something like:

```text
PhoneSide is running
--------------------
URL:     http://<MAC-LAN-IP>:47829/#t=<TOKEN>
Token:   <TOKEN>
Bind:    <MAC-LAN-IP>:47829
Actions: N in M groups  (plus custom apps and scripts)
```

Open that URL on the phone. If a QR code is printed, scan it with the phone
camera. Bookmark the page or add it to the home screen.

Once that device is approved, its browser keeps a private device secret. Opening
the same saved URL again reconnects automatically — **you do not need to rescan
the QR code** just to use the panel.

Scan the QR code again (or use the newly printed URL) when the phone or browser
is new, when the Mac's LAN IP or port changed, or when you need the admin gear
screen — for example to approve or revoke a device after rotating the master
token. An IP or port change creates a different web origin, so the old
bookmark's saved secret does not carry over; approve the device again there.

Already-approved devices keep working after a token rotation. A revoked device
can tap **Request again**, but an admin still has to approve it.

The token is stored in `.state/token` and reused on restart. The QR image is
written to `.state/panel-qr.png` when `qrencode` is available.

> The URL, token, and QR code are secrets. Anyone who has them can run the
> whitelisted actions on the Mac.

---

## Updating PhoneSide

When `PhoneSide.app` or `start.command` starts the server, it first checks the
Git remote and fast-forwards the checkout if new commits are available. The
terminal shows a line like `PhoneSide updated: 1234567 Short description` (in
the Rex tab when launched with `PhoneSide.app`).

The check is deliberately conservative:

- If you edited a tracked file (for example your own `ACTIONS` in `server.py`),
  the update is skipped so your changes are never overwritten. Commit, stash,
  or discard them first, then relaunch.
- If GitHub is unreachable, the local copy starts as usual.
- `.state/` holds the token, QR code, and device approvals. Git ignores it, so
  updates never touch it.
- A ZIP download has no Git history, so the updater checks the latest release
  ZIP instead. It replaces only the runtime files and leaves `.state/` alone.
  Forks can point it at their own archive with `PHONESIDE_RELEASE_URL`.

To update without restarting, double-click `update.command`, or run:

```bash
zsh scripts/update.sh
```

---

## Default buttons

The shipped `ACTIONS` block has 37 buttons in five tabs. Edit them to suit your
setup. Buttons marked *confirm* ask once before running; everything else is a
single tap. Tap the small **i** on a button to read what it does before running it.

The "power killer" buttons — **Wi-Fi toggle**, **Sleep**, **Restart** and
**Shut down** — ask first and show a red confirmation button labelled for the
action. **Empty trash** and **Privacy mode** are confirmed the same way.

**Wake Mac** only turns the display on; it does not bypass the lock screen. Touch
ID or Apple Watch unlock still happen on the Mac itself. **Unlock Mac** asks for
your login password on the phone, wakes the display, and types it at the lock
screen. It refuses to type if the Mac is already unlocked, and the password is
never saved. The phone encrypts it with a fresh RSA public key before sending
it, so someone merely sniffing the Wi-Fi sees ciphertext, not the password.
This is still not HTTPS: the Mac can decrypt it, and anyone who steals the
token could replay a captured request. Use it only on a trusted network.

**Apps**

| Button | Action |
|---|---|
| VSCodium | Opens VSCodium |
| Spotify | Opens Spotify |
| Discord | Opens Discord |
| Firefox | Opens Firefox |
| Terminal | Activates the first available terminal window: Rex, kitty, Ghostty, iTerm, then Terminal.app |

**System**

| Button | Action |
|---|---|
| System Settings | Opens System Settings |
| Lock Mac | Locks the screen; needs Accessibility permission |
| Wake Mac | Wakes the display; does not bypass the lock screen |
| Unlock Mac | Types a one-time password at the lock screen (*confirm*); needs Accessibility |
| Wi-Fi toggle | Turns Wi-Fi on or off |
| Bluetooth toggle | Turns Bluetooth on or off; needs `blueutil` |
| Dark / light mode | Switches Apple appearance |
| Brightness up / down | Sends the macOS brightness keys; needs Accessibility |
| Battery status | Shows charge level and time remaining in a popup |
| My LAN IP | Shows the Mac's current LAN address in a popup |
| Screenshot | Captures a PNG, then offers copy, save, phone, and delete choices; needs Screen Recording |
| Sleep Mac | Puts the Mac to sleep (*confirm*) |
| Empty trash | Empties the Finder trash (*confirm*) |
| Eject disks | Ejects all removable disks |
| Privacy mode | Mutes audio, turns Bluetooth off, and locks the screen (*confirm*) |
| Restart Mac | Restarts the Mac (*confirm*) |
| Shut down | Shuts the Mac down (*confirm*) |

**Spaces**

| Button | Action |
|---|---|
| Previous space | Moves to the Space on the left; needs Accessibility permission |
| Next space | Moves to the Space on the right; needs Accessibility permission |
| Mission Control | Opens the overview so you can pick any Space |

These use macOS's built-in **Move left/right a space** shortcuts (Control + Left/Right by default). If you changed those shortcuts, update them in System Settings → Keyboard → Keyboard Shortcuts → Mission Control. **Previous space** and **Next space** are pinned in the quick bar by default.

**Media**

| Button | Action |
|---|---|
| Play / pause | Toggles playback in the running music app |
| Next / Previous track | Skips tracks in the running music app |
| Volume up / down | Raises or lowers output volume by 10% and shows the level |
| Mute / unmute | Toggles output mute |
| Next audio output | Cycles through speakers, headphones, AirPlay, and virtual devices; needs `SwitchAudioSource` |
| Audio output | Shows the current output and all available output devices |

**Clipboard**

| Button | Action |
|---|---|
| Show clipboard | Displays the Mac's current clipboard text in a popup |
| Copy to Mac | Replaces the Mac clipboard with text typed on the phone |

Music controls target Spotify, Music, or iTunes, whichever is running. If none
of those are open, PhoneSide falls back to the macOS media keys.

**Lock Mac, Wake, Unlock, Previous/Next space, Wi-Fi, Bluetooth, and Sleep are
pinned in a quick-control bar** at the top of the panel by default, so they stay
reachable on every tab. Everything except Unlock and Sleep runs on a single tap;
Unlock asks for your password and Sleep asks once before running. Use
**Arrange buttons** to change which buttons are pinned.

Sleep, restart, and shut down end the server session. After a restart or shut
down you will need to start PhoneSide again before the phone can connect.
Privacy mode deliberately leaves Wi-Fi on so the panel stays reachable after
unlocking.

The Wi-Fi toggle is remote-safe. If another interface has an IP address, Wi-Fi
stays off. If Wi-Fi is the only network path, it turns off briefly and restores
itself after about 45 seconds so the phone panel is not locked out. For a
permanent Wi-Fi-off state, connect over Ethernet first.

---

### Arrange buttons

Tap the **☰** button in the header to open the arrangement sheet. For every
button you can:

- **↑ / ↓** — move it earlier or later. That changes its position within its tab.
- **★ / ☆** — pin or unpin it in the quick bar at the top, up to 12 buttons.
- **Hide / Show** — remove it from the tabs or bring it back. Hidden buttons are
  still listed in the arrangement sheet so you can restore them. You can also
  tap **Hide this button** in a button's **i** popup; once it disappears, use
  this sheet to show it again. The same popup has **☆ Add to favorites** (or
  **★ Remove from favorites**) to pin the button to the top quick bar.
- **Reset to default** — restore the original order, pins, and visibility.

Changes are saved to `.state/layout.json` on the Mac and shared by every
approved device. They survive restarts. This does not change the whitelist
itself; hidden buttons still exist on the server.

### Button notes

Every button carries a short note. Tap the small **i** badge on a tile or quick
button to read it, then choose **Run**, **☆ Add to favorites** /
**★ Remove from favorites**, **Hide this button**, or **Cancel**. Favoriting
pins the button to the top quick bar (up to 12 buttons; unpin one in
**Arrange buttons** if it is full). Hiding removes it from the tabs and quick
bar immediately; restore it later in **Arrange buttons**. Both choices save the
layout on the Mac. Buttons with *confirm* show the same note in their
confirmation dialog, and text-input
buttons show it while you type. This is meant to prevent surprises from Sleep,
Empty trash, Privacy mode, Restart, Shut down, and Copy to Mac.

### Live status badges

A compact row under the quick controls shows **Mac online**, **volume**,
**mute**, and **battery level**. The panel calls the authenticated `/status`
endpoint every 3 seconds and updates the chips in place; the page does not
reload, and no action button is run. The server caches the reading for 2.5
seconds, so several phones polling together still make few system calls.

- Volume and mute come from `osascript`; battery comes from `pmset`.
- A `+` next to the battery percentage means it is charging or charged. Low
  battery turns the chip red/amber.
- Desktop Macs without a battery show **No battery**.
- If the poll fails, the reach chip says **Offline**. The last known values stay
  visible, so you can still see the panel while diagnosing the connection.
  A sleeping Mac cannot answer, so Offline also covers sleep and shutdown.

### Filter buttons

Type in the **Filter buttons** field to search across every tab at once. It
matches button labels, action names, group names, and button notes; matching
tiles show their group name so you know where they live. Pinned buttons are
included, hidden buttons are not. A count shows how many matches were found.
Use **×** or the Escape key to clear the filter, or tap a tab to return to that
group.

### Theme presets

The **◐** button next to the filter cycles through three phone-local themes:

| Theme | Look |
|---|---|
| Standard | The default dark blue/teal panel with soft gradients |
| OLED | True black, no gradients, and muted grey separators |
| Contrast | True black, white borders, bright yellow accent, and high-contrast text |

The choice is saved in the browser's `localStorage` and applies before the
panel loads. It is per device: changing it on one phone does not change the
others, and it does not touch the server or the shared layout.

### Screenshot options

Tapping **Screenshot** captures the Mac screen to a temporary file and then
opens a sheet with four choices:

| Choice | What it does |
|---|---|
| Copy to clipboard | Puts the PNG image on the Mac clipboard, not the Desktop |
| Save to Downloads | Copies it to `~/Downloads/PhoneSide-YYYYMMDD-HHMMSS.png` |
| Copy to phone | Shows the image in the panel so you can long-press to save or share it |
| Delete | Removes the temporary PNG from the Mac |

The image is staged at `.state/screenshot.png` and is private to the server.
Nothing is written to the Desktop or Downloads until you choose it. A new
capture overwrites the previous staged image. **Copy to phone** does not upload
the image anywhere: it fetches the PNG from the local server and displays it in
your browser. On iOS, long-press the image to **Save Image** or **Share**.

---

## Adding your own apps

Tap the **+** button in the panel header to add or remove app buttons without
editing `server.py`.

- The app list is generated from the standard macOS app folders, so you pick
  from apps that are actually installed.
- Typing part of a name shows matching apps, so `teams` suggests
  `Microsoft Teams`. If a short name matches exactly one installed app, the
  server resolves it automatically.
- The server re-checks the app with `open -Ra` before saving. Unknown apps are
  rejected, and near matches are suggested in the error message.
- You can override the button label, tab, and emoji icon. Defaults are the app
  name, `Apps`, and a rocket emoji.
- Changes take effect immediately; no server restart is needed.
- Saved apps live in `.state/custom-apps.json` and are loaded on every start,
  so they survive closing the terminal and rebooting.

Only app launches are supported. The panel never accepts shell commands,
scripts, or arbitrary argv from the form. Each saved button is stored as a fixed
`/usr/bin/open -a <app>` command and is still protected by the bearer token.

If an app is uninstalled later, its button remains but will fail when tapped.
Remove it from the same manager screen.

---

## How it works

- `server.py` contains the HTTP server and the `ACTIONS` whitelist.
- `panel.html` is a self-contained UI. It fetches `/actions` and builds the tabs
  and buttons from the server response.
- The phone authenticates with `Authorization: Bearer <token>`. The QR-code
  token is the admin token; devices you approve get their own secret.
- Actions run as fixed argv lists with `shell=False`.
- Phone input is sent to stdin or appended as one argv item. It is never
  interpolated into a shell command or AppleScript source.
- The server binds to one LAN IPv4 address by default, not every interface.

### HTTP endpoints

| Method | Path | Purpose |
|---|---|---|
| `GET` | `/` | Panel UI |
| `GET` | `/health` | Health check |
| `GET` | `/crypto` | Ephemeral RSA public key for encrypted requests |
| `GET` | `/status` | Cached volume, mute, battery, and reachability, authenticated |
| `GET` | `/actions` | Action list, authenticated |
| `POST` | `/action/<name>` | Run one whitelisted action, authenticated |
| `GET` | `/pair/status` | Pairing status for a device secret |
| `POST` | `/pair/request` | Ask for approval (no master token needed) |
| `GET` | `/devices` | Pending and approved devices, master token only |
| `POST` | `/pair/approve` | Approve a request, master token only |
| `POST` | `/pair/deny` | Deny a request, master token only |
| `POST` | `/pair/revoke` | Remove an approved device, master token only |
| `GET` | `/installed-apps` | Installed app names, authenticated |
| `GET` | `/custom-apps` | Saved custom apps, authenticated |
| `POST` | `/custom-apps` | Add or replace a custom app, authenticated |
| `POST` | `/custom-apps/delete` | Remove a custom app, authenticated |
| `GET` | `/scripts` | Scripts and their contents, authenticated |
| `POST` | `/scripts` | Create or replace a script, authenticated |
| `POST` | `/scripts/delete` | Remove a script, authenticated |
| `POST` | `/layout` | Save button order, pins, and hidden buttons, authenticated |
| `GET` | `/screenshot/image` | Current staged PNG for the phone, authenticated |
| `POST` | `/screenshot/copy` | Copy staged PNG to the Mac clipboard, authenticated |
| `POST` | `/screenshot/save` | Save staged PNG to `~/Downloads`, authenticated |
| `POST` | `/screenshot/delete` | Delete the staged PNG, authenticated |
| `GET` | `/favicon.ico` | Empty favicon response |

---

## Security model

PhoneSide is a trusted-LAN tool, not an internet service.

- **Token = control.** Keep the terminal output, token, and QR code private. The
  setup URL puts the token in a `#t=` fragment, so browsers never send it in the
  page request; older `?t=` links still work.
- **Device approval.** A new phone must request access; nothing works until you
  approve it from the admin panel. Approved devices stay approved until revoked.
- **No HTTPS, but encrypted credentials.** The phone fetches a fresh RSA public
  key from the Mac and encrypts the token (plus a timestamp and a one-time
  nonce) before every request. A passive sniffer sees ciphertext, not a reusable
  token, and a captured request cannot be replayed. The **Unlock Mac** password
  uses the same encryption and is never stored. Old plain-Bearer requests still
  work for command-line clients, but the phone never sends them. This is not HTTPS:
  someone who gets the token from the Mac or the phone can issue fresh requests.
  Use WPA2/WPA3 Wi-Fi that you control.
- **Whitelist only.** `ACTIONS`, custom apps, and files you place in
  `~/.phoneside/scripts` are the complete list of capabilities.
- **No shell from the phone.** `cmd` is an argv list. Pipes, redirects, `&&`,
  and shell expansion are not supported. Script text you write on the phone is
  saved as a file and run as written, so treat the script editor like remote
  code execution: only approve devices you trust.
- **Approved devices can write scripts.** The ⌘ manager does not require the
  master token — any approved phone can add, edit, or remove scripts. Use
  **Revoke** in the admin (⚙) panel to remove a device's access.
- **Runs as your user.** Every action has your macOS user's privileges.
- **Unusual port.** The default is `47829`, which avoids common port collisions
  and casual scanning. This is not the security boundary; the token and device
  approval are. Override it with `--port <number>`.
- **Rate limit.** Five wrong tokens in 60 seconds blocks that IP for 60 seconds.
- **Origin check.** Cross-origin POSTs and CORS preflights are refused.
- **Optional IP allowlist.** `--allow-ip` rejects clients other than the listed
  addresses.
- **Off when not used.** Stop the server with Ctrl+C. There is no auto-start by
  default.
- **Never commit `.state/`.** It contains the token and QR code.

If the token leaks or the phone is lost, rotate it:

```bash
python3 server.py --new-token
```

Then scan the new QR code. The old token stops working. Approved device secrets
are separate from the master token, so they keep working after a rotation.

### Pairing devices

Nobody can use the panel until you approve their device.

1. Open the panel URL on the new phone.
2. Enter a name under **new device** and tap **Request access**.
3. On the Mac, open the QR-code URL (the master token) and tap the gear button
   in the panel header.
4. Tap **Approve** on the pending request. The phone opens automatically.

Approved devices have no expiry — they stay in forever until you tap **Revoke**
on the **Approve devices** screen. **Deny** discards a pending request. Pairing
requests are rate-limited to five per minute per IP.

Two token types exist:

| Token | Who has it | Can do |
|---|---|---|
| Master token | The QR code / terminal | Everything, including approving and revoking devices |
| Device secret | Generated in that browser | Use buttons, add and remove custom apps |

Only the master token can open the gear screen. A device cannot approve itself
or another device. The device secret is random, stored in that browser's
`localStorage`, and never printed to the terminal in full.

This is still a trusted-LAN mechanism, not internet-grade identity. Anyone with
physical access to an approved phone could copy its browser storage. Revoke that
device if it is lost.

### Optional IP allowlist

The macOS firewall filters by application, not by source IP. To restrict the
panel to a specific phone, use PhoneSide's client allowlist:

```bash
python3 server.py --allow-ip 192.168.1.50
```

Multiple addresses are supported:

```bash
python3 server.py --allow-ip 192.168.1.50 --allow-ip 192.168.1.51
python3 server.py --allow-ip 192.168.1.50,192.168.1.51
```

Loopback and the Mac's own bind address are added automatically for local
testing. Other clients receive `403 Forbidden` before the token is checked.

For a stable allowlist, reserve the phone's IP in the router's DHCP settings.

---

## Configuration: buttons

Edit the `ACTIONS` dict near the top of `server.py`. Save the file, stop the
server, and start it again. Refresh the phone page afterward.

Each action looks like this:

```python
"name": {
    "label": "Button text",
    "group": "Tab name",
    "icon": "🚀",
    "cmd": ["/absolute/path", "arg1", "arg2"],
    "confirm": True,          # optional
    "timeout": 60,            # optional, seconds
    "done": "Message after success",
    "show_output": True,      # optional
    "input": {                # optional
        "label": "What to type",
        "placeholder": "...",
        "target": "stdin",    # "stdin" or "arg"
        "multiline": True,
    },
},
```

### Open an app

```python
"notes": {
    "label": "Notes",
    "group": "Apps",
    "icon": "🗒️",
    "cmd": ["/usr/bin/open", "-a", "Notes"],
    "done": "Opened Notes.",
},
```

Use the exact app name. Test it first:

```bash
open -a "Notes"
```

### Open a URL

```python
"calendar": {
    "label": "Calendar",
    "group": "Web",
    "icon": "📅",
    "cmd": ["/usr/bin/open", "https://calendar.google.com"],
    "done": "Opened Calendar.",
},
```

### Run a Shortcut

Create the shortcut in Shortcuts.app first, then use its exact name:

```python
"shortcut_demo": {
    "label": "My Shortcut",
    "group": "Mac",
    "icon": "⚡",
    "cmd": ["/usr/bin/shortcuts", "run", "My Shortcut Name"],
    "timeout": 60,
},
```

`shortcuts list` prints the available shortcut names.

### Ask for text

```python
"say_custom": {
    "label": "Say something",
    "group": "Mac",
    "icon": "🗣️",
    "cmd": ["/usr/bin/say", "-f", "/dev/stdin"],
    "input": {
        "label": "What should it say?",
        "placeholder": "Hello from PhoneSide",
        "target": "stdin",
        "multiline": False,
    },
    "timeout": 60,
    "done": "Spoken on the Mac.",
},
```

- `target: "stdin"` pipes the text to the command's stdin.
- `target: "arg"` appends the text as one argv item.
- Text is capped at 4,000 characters.

### Run a script

```python
"backup": {
    "label": "Backup",
    "group": "Mac",
    "icon": "💾",
    "cmd": ["/bin/zsh", "/Users/you/bin/backup.sh"],
    "confirm": True,
    "timeout": 300,
    "done": "Backup finished.",
},
```

Only add scripts you trust. The script runs with your macOS user's privileges.
`cmd` does not use a shell.

### Custom script folder

If you would rather not edit `server.py`, put `.sh` or `.py` files in (or use
the phone editor described below):

```text
~/.phoneside/scripts/
```

PhoneSide creates the folder on first launch. Reload the page on your phone (or
tap **Reload scripts** in the System tab) and each file becomes a button in a
**Scripts** tab:

```bash
mkdir -p ~/.phoneside/scripts
cat > ~/.phoneside/scripts/backup.sh <<'SH'
#!/bin/zsh
/usr/bin/rsync -a ~/Documents/ ~/Backup/Documents/
SH
chmod +x ~/.phoneside/scripts/backup.sh
```

The button label comes from the filename (`backup.sh` → “Backup”). `backup.sh`
runs with `/bin/zsh`; `backup.py` runs with `/usr/bin/python3`. The phone never
sends a path or script text — the server builds a fixed argv from the local
file. Scripts outside this folder are not exposed.

To change the label, tab, icon, confirmation, timeout, or note, add an optional
`config.json` in the same folder:

```json
{
  "backup.sh": {
    "label": "Run backup",
    "group": "Tools",
    "icon": "💾",
    "confirm": true,
    "timeout": 300,
    "note": "Syncs Documents to the backup drive."
  }
}
```

New and edited files are picked up automatically when the panel reloads; deleted
files disappear from the whitelist. Keep the folder private (`chmod 700
~/.phoneside/scripts`) and remember that **any approved device can run every
script in it** with your user privileges.

### Write scripts on the phone

Tap **⌘** in the panel header to open the script manager. It lists every script
with its contents and lets you:

- **Add** a `.sh` or `.py` script by typing a filename and pasting the body.
- **Edit** an existing script — tap **Edit**, change the text or the button
  settings, then **Save script**. The filename is locked while editing; tap
  **New script** to start a different one.
- **Delete** a script — tap **Delete**, then **Confirm?** to disarm the
  two-tap confirm.

The optional fields map to `config.json`: label, tab/group, icon, info note,
timeout (1–300 seconds), and a confirmation prompt. Scripts run immediately
after saving; no server restart is needed. `.sh` files run with `/bin/zsh`,
`.py` files with `/usr/bin/python3`, and an initial `chmod +x` is not required.

Filenames are strictly validated: 1–64 characters, letters/numbers/spaces/dots/
dashes/underscores only, no `..`, and a mandatory `.sh` or `.py` ending. The
phone cannot send a path or choose an interpreter; the server builds a fixed
argv from the local file. Scripts are capped at 16 KB, are written atomically
with private permissions, and symlinks are refused.

This editor is deliberately powerful: **any approved device can rewrite a
script and thereby run arbitrary code as your macOS user.** Only approve
phones you trust, and revoke access from the ⚙ panel if one is lost.

### Placeholders

Inside `cmd`:

- `{home}` becomes the current user's home directory.
- `{app}` becomes the folder containing `server.py`, so bundled scripts work
  wherever the project is installed.
- `{ts}` becomes a timestamp such as `20260101-120000`.

Example:

```python
"cmd": ["/usr/sbin/screencapture", "-x", "{home}/Desktop/shot-{ts}.png"],
```

### Change, move, or remove buttons

- Change `label`, `icon`, or `done` to rename a button.
- Change `group` to move it to another tab.
- Delete the whole block to remove a button.
- Add or change `note` to update the explanation shown in the info popup.
  Built-in notes live in the `ACTION_NOTES` table.
- Tab order follows the first appearance of a group in `ACTIONS`.
- Button order follows the order of blocks in `ACTIONS`, unless a layout saved
  from the phone overrides it. See [Arrange buttons](#arrange-buttons).
  Editing `ACTIONS` still requires a server restart.

### Validate the configuration

```bash
cd PhoneSide
python3 -m py_compile server.py
python3 -c "import server; print(server.validate_actions(server.ACTIONS))"
```

If an action is malformed, the server reports the action name and the problem.

---

## Phone setup

1. Connect the phone and Mac to the same trusted Wi-Fi or LAN. Guest networks
   and AP/client isolation can block phone-to-Mac traffic.
2. Open the printed URL, or scan the QR code.
3. If the page asks for a token, enter the token printed by the server.
4. Add the page to the phone's home screen for quick access.
5. Use the fullscreen button in the panel.
6. Keep the phone charged. For a wired mouse, use a USB-C hub with power
   delivery; a Bluetooth mouse is simpler.

The panel avoids newer browser APIs and uses `fetch`, async/await, and CSS grid,
so it also works on older Android browsers.

---

## macOS permissions

The server itself needs no special permission, but some actions do.

| Action | Permission |
|---|---|
| Screenshot | Screen Recording for Terminal or `python3` |
| Lock screen | Accessibility and Automation for System Events |
| Dark / light mode | Automation for System Events |
| Brightness up / down | Accessibility for System Events (sends key codes) |
| Sleep / Restart / Shut down | Automation for System Events |
| Empty trash / Eject disks | Automation for Finder |
| Bluetooth toggle / Privacy mode | Bluetooth permission for the terminal app running the server |
| Audio output switcher | `switchaudio-osx` (installed by the Brewfile) |
| Media apps | Automation permission for Spotify, Music, or iTunes |
| Shortcuts | Automation permission for Shortcuts |
| Local network | Allow the macOS local-network prompt |
| Firewall | Allow incoming connections for `python3` or Terminal |

After granting Screen Recording, quit and reopen Terminal, then restart the
server.

### Permission popups on launch

`launch.sh` runs `request-permissions.sh` in the background when PhoneSide
starts. It performs a tiny screen capture, queries System Events, and reads the
Bluetooth power state. macOS shows its normal permission popups for anything
that has not been approved yet. Approve them for whichever terminal is running
the server (Rex, iTerm, kitty, Ghostty, Terminal.app, and so on). macOS grants
these permissions per app, so a terminal you have not used before may prompt
again.

macOS cannot grant permissions from a script, and a permission that was
previously denied will not prompt again. In that case, enable it manually in
**System Settings → Privacy & Security**.

### Firewall

macOS's application firewall filters by application, not source IP. If it is
enabled:

1. Allow incoming connections for `python3` or Terminal.
2. Make sure **Block all incoming connections** is off.
3. Use `--allow-ip` if you want a source-IP restriction.

Do not expose the port to the public internet.

---

## CLI reference

```bash
python3 server.py                    # start
python3 server.py --port 47830       # different port (default: 47829)
python3 server.py --host 127.0.0.1   # local testing only
python3 server.py --new-token        # rotate token, then start
python3 server.py --print-token      # print token and exit
python3 server.py --allow-ip 192.168.1.50
python3 server.py --allow-ip 192.168.1.50,192.168.1.51
```

Use `--host` with the Mac's LAN IP if auto-detection picks the wrong interface,
such as when a VPN or multiple adapters are present.

### Find the Mac's LAN IP

```bash
ipconfig getifaddr en0
```

Or inspect all interfaces:

```bash
ifconfig | grep "inet "
```

### QR code

If `qrencode` is installed, the server prints a terminal QR code and writes
`.state/panel-qr.png`. Otherwise it prints the URL and token only.

---

## Project structure

```text
PhoneSide/
  server.py        # HTTP server + ACTIONS whitelist
  panel.html       # self-contained UI
  Brewfile         # Homebrew dependencies for every optional feature
  scripts/         # bundled helper scripts
    launch.sh       # permission check, then start server
    request-permissions.sh
    open-terminal.sh
    toggle-wifi.sh
    toggle-bluetooth.sh
    lan-ip.sh
    screenshot.sh
    privacy-mode.sh
    media-control.sh
    audio-output.sh
    set-clipboard.sh
    update.sh        # git pull or release-ZIP update; safe on launch
    build-launcher.sh
    make-release.sh  # builds PhoneSide.zip
    sign-and-notarize.sh  # optional release signing
  PhoneSide.app    # optional launcher; targets Rex, the primary test terminal
    Contents/MacOS/PhoneSide       # universal compiled launcher
    Contents/Resources/PhoneSideLauncher.sh
  launcher/        # source for the compiled launcher
  start.command    # macOS double-click launcher
  update.command   # manual update
  README.md
  TLDR.md
  LICENSE
  .gitignore
  .state/          # generated at runtime; never commit
    token
    panel-qr.png
    custom-apps.json  # added from the phone panel
    devices.json      # pairing requests and approved devices
    layout.json       # button order, pins, and hidden buttons
    screenshot.png    # staged screenshot until you choose an option
```

---

## Troubleshooting

### Phone cannot reach the Mac

- Are both on the same trusted LAN?
- Is the server still running?
- Is the IP correct? Use the URL printed at startup.
- Is the Mac firewall allowing `python3` or Terminal?
- Is a phone VPN active?
- Is router AP/client isolation enabled?
- Is the Mac awake?

Check from the Mac:

```bash
curl http://<MAC-LAN-IP>:47829/health
```

Expected:

```json
{"ok":true,"app":"PhoneSide"}
```

### HTTP status codes

- `401` — wrong or missing token, or the device was revoked.
- `403` — cross-origin request, client blocked by `--allow-ip`, a pending
  device waiting for approval, or a non-admin using an admin endpoint.
- `429` — too many wrong tokens or pairing requests; wait one minute.
- `404` — unknown action; refresh after restarting the server.

### Screenshot is blank

Grant Screen Recording to Terminal or `python3`, then restart Terminal and the
server. If the capture succeeds but the **Copy to phone** view is blank, reload
the panel and tap Screenshot again. To save the image to your phone's Photos,
use **Copy to phone** and long-press the displayed image, then choose **Save
Image**.

### Lock screen does nothing

Grant Accessibility and Automation to the terminal app running the server. If
it still fails, remove that button or replace it with a Shortcut.

### Bluetooth toggle fails

Install all helpers with `brew bundle --file Brewfile` (or just
`brew install blueutil`). On recent macOS versions, grant Bluetooth permission
to the terminal app running PhoneSide, then restart the server.

### Status badges show Offline

The badges poll `/status` every 3 seconds. Offline means the phone could not
complete that request: the server was stopped, the Mac slept or shut down, the
network changed, or the device token was revoked. Unlock the panel or approve
the device again, then reload the page. The other chips keep their last values
until a successful poll; they are indicators, not stored history.

### Audio output switching fails

Install all helpers with `brew bundle --file Brewfile` (or just
`brew install switchaudio-osx`), then restart PhoneSide.
The button cycles through whatever output devices macOS currently exposes,
which may include AirPlay and virtual devices such as Teams Audio. Some virtual
devices revert automatically when their app is not using them; that is macOS
behavior, not a PhoneSide setting.

### Clipboard shows nothing

The Mac clipboard may hold an image or another non-text format; PhoneSide only
reads text. If you expected text, copy it again as plain text. Clipboard
contents are not logged by the server, but any approved device can read them,
so avoid copying passwords while the panel is open.

### Wi-Fi toggle disconnects the panel

If Wi-Fi is the only network path, the panel goes away for about 45 seconds and
then comes back automatically. Use a wired connection if you want Wi-Fi to stay
off. After toggling, refresh the page if the IP address changed.

### Port already in use

```bash
lsof -nP -iTCP:47829 -sTCP:LISTEN
```

Stop the other process or start PhoneSide on another port:

```bash
python3 server.py --port 47830
```

### QR code will not scan

Open `.state/panel-qr.png` on the Mac and scan the larger image, or type the URL
and token manually.

---

## Limitations

- macOS only; actions call macOS binaries.
- No HTTPS. Use it only on a trusted LAN; the token and unlock password are
  encrypted in the browser, but other action contents are not.
- Not a remote desktop and not a second-display tool.
- The whitelist is only as safe as the commands you add.
- The phone is a client; it needs a browser but no app.

---

## Contributing

Issues and pull requests are welcome.

- Keep actions whitelisted.
- Avoid arbitrary shell execution.
- Do not commit tokens, QR codes, personal paths, or machine-specific data.
- Test changes with `python3 -m py_compile server.py` before opening a pull
  request.

---

## License

MIT. See [LICENSE](LICENSE).
