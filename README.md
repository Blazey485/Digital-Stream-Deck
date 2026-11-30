# MacSide

<div align="center">

<img src="core/Logo.png" alt="MacSide logo" width="170" />

<h3>Control your Mac from your phone — locally.</h3>

<p>
  <a href="https://github.com/Blazey485/MacSide/releases/latest/download/MacSide.dmg"><img src="https://img.shields.io/badge/Download-MacSide.dmg-2ea44f?style=for-the-badge&amp;logo=apple" alt="Download MacSide.dmg" /></a>
  <a href="https://github.com/Blazey485/MacSide/releases/latest"><img src="https://img.shields.io/badge/Release-latest-blue?style=for-the-badge&amp;logo=github" alt="Latest release" /></a>
  <a href="#quick-start"><img src="https://img.shields.io/badge/Start-here-7c3aed?style=for-the-badge&amp;logo=rocket" alt="Quick start" /></a>
</p>

<p>
  <img src="https://img.shields.io/badge/macOS-11%2B-blue?style=flat-square" alt="macOS 11+" />
  <img src="https://img.shields.io/badge/runtime-stdlib%20only-green?style=flat-square" alt="stdlib only" />
  <img src="https://img.shields.io/badge/network-Trusted%20LAN-orange?style=flat-square" alt="Trusted LAN" />
  <img src="https://img.shields.io/badge/cloud-none-lightgrey?style=flat-square" alt="No cloud" />
</p>

</div>

A local, whitelist-only control panel for **macOS**, driven from a phone browser.

MacSide runs a small HTTP server on the Mac. The phone opens a page of large
buttons served from `core/panel.html`, `panel.css`, and `panel.js`. Each button
runs one predefined action. The panel does **not** expose arbitrary shell
commands, argv, or arbitrary file access. **No phone app, no cloud, no
third-party Python packages.** Trusted LAN only; do not expose the port to the
internet. macOS only; Windows is unsupported.

> [!TIP]
> Enable your browser's **Desktop mode** for more room and a horizontal layout;
> the portrait phone layout can feel crowded.

<table>
  <tr>
    <td align="center">🧩<br /><b>Whitelist-only</b><br />Predefined buttons, not a remote shell</td>
    <td align="center">📱<br /><b>Phone browser</b><br />No app store or cloud account</td>
    <td align="center">🖥️<br /><b>Native control center</b><br />Menu-bar app manages the server</td>
    <td align="center">🔐<br /><b>Encrypted admin auth</b><br />RSA-OAEP-SHA256, fail-closed</td>
  </tr>
</table>

<table align="center">
  <tr>
    <td align="center">📱<br /><b>Phone browser</b><br /><small>same trusted LAN</small></td>
  </tr>
  <tr>
    <td align="center">⬇️<br /><small>QR + #t=token</small></td>
  </tr>
  <tr>
    <td align="center">🖥️<br /><b>MacSide.app</b><br /><small>menu-bar control center</small></td>
  </tr>
  <tr>
    <td align="center">⬇️</td>
  </tr>
  <tr>
    <td align="center">⚙️<br /><b>Bundled Python server</b><br /><small>localhost / LAN</small></td>
  </tr>
  <tr>
    <td align="center">⬇️</td>
  </tr>
  <tr>
    <td align="center">✅<br /><b>Whitelisted macOS actions</b><br /><small>admin gate for dangerous ones</small></td>
  </tr>
</table>

See [TLDR.md](TLDR.md) for the short version, [INSTALL.md](INSTALL.md) for the pretty install guide, or [INSTALL.txt](INSTALL.txt) for plain text.

## Contents

- [Quick start](#quick-start)
  - [Requirements](#requirements)
  - [Download (macOS)](#download-macos)
  - [Start](#start)
    - [Mac app control center](#mac-app-control-center)
    - [Other terminals](#other-terminals)
  - [Connect phone](#connect-phone)
    - [Home-screen shortcut](#home-screen-shortcut)
- [Using the panel](#using-the-panel)
  - [Built-in actions](#built-in-actions)
  - [Extra pages](#extra-pages)
- [Add your own buttons](#add-your-own-buttons)
  - [Installed apps](#installed-apps)
  - [Custom scripts](#custom-scripts)
  - [Run in Terminal](#run-in-terminal)
  - [Edit `ACTIONS`](#edit-actions)
- [Security](#security)
  - [Auth](#auth)
  - [Runtime state](#runtime-state)
- [HTTP API](#http-api)
- [Permissions](#permissions)
- [Updates and releases](#updates-and-releases)
- [Commands](#commands)
- [Project files](#project-files)
- [Limitations](#limitations)
- [License](#license)

## Quick start

### Requirements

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

### Download (macOS)

> [!IMPORTANT]
> **Recommended:** download [**MacSide.dmg**](https://github.com/Blazey485/MacSide/releases/latest/download/MacSide.dmg), open it, drag **MacSide.app** to **Applications**, then open **MacSide**. The DMG contains only the app (plus the Applications shortcut) — no extra folders to manage.

**One-line Terminal install (single app):**

```bash
curl -fsSL 'https://github.com/Blazey485/MacSide/releases/latest/download/MacSide.dmg' -o MacSide.dmg && open MacSide.dmg
```

After the DMG opens, drag **MacSide.app** to **Applications** and launch it from there. `curl -fsSL` verifies HTTPS certificates and avoids browser quarantine flags.

**Scriptable ZIP (optional):** if you want the full source/runtime layout in a folder, use [MacSide.zip](https://github.com/Blazey485/MacSide/releases/latest/download/MacSide.zip). It contains `MacSide.app` with the complete runtime bundled at `MacSide.app/Contents/Resources/MacSide/`, plus docs and command wrappers at the top level. No Git history, no `.state/`.

Releases are published as unsigned community builds (no Apple Developer account required). Downloading with `curl` avoids browser quarantine. If macOS blocks the app after a browser download, run `xattr -dr com.apple.quarantine /Applications/MacSide.app` once, or right-click MacSide.app → Open → Open. Automatic in-app updates still verify signed/notarized releases when `MACSIDE_TEAM_ID` is configured.

### Start

#### Mac app control center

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

#### Other terminals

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

### Connect phone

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

#### Home-screen shortcut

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

---

## Using the panel

- A bottom navbar keeps the phone UI simple:
  **Home · Actions · More · Help · Settings**. Home is its own full screen with the
  clock, live status, and pinned buttons; use **Hide pinned** there or
  **Settings → Customize view** to hide them. Actions has the group chips and
  filter. More puts **Scenes** and **Backup** first, with the other panels under
  **All panels**. Help opens this guide as a popup. Settings holds setup tools
  and rare actions.
- **Settings → Customize view** is saved per phone. Turn on **Only pinned + status**
  for a screen with a 3-column pinned grid and live Mac status; in landscape it
  uses the whole screen instead of the side rail. You can also hide individual
  groups such as **Apps**, **System**, and **Media**. Pinned buttons and status
  chips each have their own toggle; **Show all groups** restores the tabs.
- Six themes (Standard, OLED, Contrast, Ocean, Sunset, Forest) saved per phone;
  **◐** or **Settings → Change theme** opens a picker with a color preview for
  each theme; tap one to apply it. The app's **Themes** tab only sets the default
  for phones that have never chosen a color; an existing phone color is never
  overwritten. Filter searches visible group/label/name/note; hidden excluded,
  pinned included.
- **i** shows note, Run, favorite/unfavorite, hide. **Settings → Arrange buttons**
  reorders, pins as many buttons as you like, hides/restores, reset default.
  Layout `.state/layout.json`, shared.
- Live chips: online/offline, volume, mute, battery/charging; 3s UI poll,
  2.5s server cache. A successful action clears the cache and refreshes the chips
  right away, so Mute/unmute and volume changes stay in sync. Media group adds a
  tappable now-playing card for Spotify/Music that opens playback controls.
  Browser screen wake lock when supported.
- **More:** Scenes and Backup up front; Sound, Find, System, Clips, Stats, and
  History under **All panels**. Phones open Home by default.
  **Settings:** approve devices (master token), arrange, apps, manage scripts
  (master token), theme, **Customize view**, and **Show all buttons** (saved per
  phone). Approved phones can still use ordinary whitelisted buttons.
  The **⛶** button in the top bar toggles fullscreen and hides the bottom navbar;
  tap it again to return to normal.
  See [Extra pages](#extra-pages).
- Confirm on Unlock, Wi-Fi, Sleep, Empty trash, Quiet + lock, Restart, Shut down;
  custom scripts can opt in. **Refresh scripts** lives in Settings. Unlock,
  Sleep, Screenshot, Empty trash, Restart, Shut down, and Read clipboard require
  the master token (admin); approved phones can still run ordinary buttons.

Default pinned on fresh installs: **Lock, Wi-Fi, Bluetooth, Sleep** (favorite
more in **i** or Arrange; saved layouts keep your choices).

### Built-in actions

Shipped `ACTIONS`: **41 buttons**. Restart server after editing `core/server.py`;
reload page. Internal names in `GET /actions`. Buttons marked **(menu)** are
available from **Settings → More actions** and hidden from the grid by default.

- **Apps (5):** VSCodium, Spotify, Discord, Firefox, Terminal (first installed
  Rex/kitty/Ghostty/iTerm/Terminal; no new session).
- **System (22):** System Settings (menu), Refresh scripts (menu), Find my Mac,
  Send note (menu), Force note (menu), Lock, Wake, Unlock, Wi-Fi, Bluetooth,
  Dark/light, Brightness up/down, Battery (menu), LAN address (menu), Screenshot,
  Sleep, Empty trash (menu), Eject disks (menu), Quiet + lock (menu), Restart
  (menu), Shut down (menu).
- **Spaces (3):** Previous, Next, Mission Control. Prev/next use built-in
  Move left/right a space (Ctrl+Left/Right default); enable in System Settings.
  No direct Desktop-N switching.
- **Media (9):** Play/pause, Next track, Previous track, **Set volume** (fourth),
  Next output (menu), Current output (menu), Output list (menu), Choose output
  (menu), Mute/unmute. **Choose output** opens a button for each detected device.
  Tap the now-playing card in Media to open a popup with Play/pause, Next, and
  Previous. Spotify/Music/iTunes else media keys; audio output needs
  `switchaudio-osx`; exact volume 0–100 via slider.
- **Clipboard (2):** Read clipboard and Send to clipboard (both menu). Clipboard
  may contain secrets; Send to clipboard replaces it. No shell interpretation.

Details: **Send note** is a normal notification, so Focus/Do Not Disturb can hide
it unless Script Editor is allowed. **Force note** uses a dialog instead: it shows
even during Focus, briefly takes focus, and closes after 10 seconds. **Wake** does
not bypass lock. **Unlock** one-time masked login password, encrypted,
Accessibility, only if locked, never saved. **Use Unlock only on a secure,
trusted Wi-Fi network.** **Screenshot** staged
PNG, not Desktop; choose Mac clipboard, Downloads, phone, Delete; Screen
Recording. **Wi-Fi** remote-safe ~45s restore if no wired fallback; **Quiet + lock**
keeps Wi-Fi on. **Sleep** unreachable until wake; **Restart/Shut down** server not
running afterward. **Empty trash** permanent. Actions run as your macOS user.

### Extra pages

Home is the landing page. **Scenes** and **Backup** are the two front pages in
the bottom **More** tab; the rest live under **All panels**:

- **Home:** clock, live status cards, as many pinned buttons as you like, and
  one-tap links to Scenes, System, and Ping.
- **Scenes:** whitelisted mini-routines defined in `core/server.py`, plus scenes
  built on the phone. A scene may only call existing actions and never accepts
  commands from the phone; admin-only buttons cannot be chained into a scene.
  Built in: Movie time, Focus mode, Presenting, Leave desk. **Make a scene** lets
  any approved phone save up to 12 scenes, each with up to 8 steps chosen from
  no-input buttons. `unlock`, `sleep`, `restart`, `shutdown`, `empty_trash`,
  `screenshot`, `clipboard_get`, and `reload_scripts` are refused. Custom scenes
  live in `.state/custom-scenes.json` and can be edited or deleted from the same
  page. Scenes stop at the first failed step; password/input steps are not allowed.
- **Sound:** volume slider, next output, and a tap-to-switch list of exact audio
  output names. Needs `switchaudio-osx` (`brew install switchaudio-osx`).
- **Find:** big **Ping my Mac** button plays a sound three times and shows a
  notification. **Write a note** sends a short message (trimmed to 180 chars)
  as one argv item to AppleScript. Nothing is unlocked or changed.
- **System:** read-only CPU load, memory, disk, uptime, macOS version, computer
  name, LAN IP, audio output, and battery. Cached for 10 seconds.
- **Clips:** save short notes on the Mac (max 10, 2000 chars each) and copy any
  of them back to the Mac clipboard with one tap. Stored in a private file;
  **never put passwords or codes here**. Master token can clear the list.
- **Stats:** bar charts of most-used buttons and the last 7 days, computed from
  the activity log. Refresh button included.
- **Backup:** every change to layout, apps, scenes, clips, or scripts writes a
  private snapshot to `~/.macside/backup.json` and keeps the last 9 older
  copies in `~/.macside/backups/`. Backups hold up to 30 scripts. To recover
  something, open **Backup** and tap **Restore auto backup** or pick an
  **Earlier copy** dated just before the mistaken delete. Restoring first
  snapshots the pre-restore state and then replaces the current lists, so
  download a copy first if unsure. **Download backup** keeps a JSON file off
  the Mac; **Import file** brings one back. The master token is required to
  restore. Tokens, approved devices, and activity history are never backed up
  or changed.
- **Settings → Reset everything to default** is a confirmed, admin-only button at
  the bottom of the Settings popup. It saves a restore point first, then clears
  custom apps, scripts, scenes, clips, and the saved layout. Undo it from Backup.
- **History:** last 100 button/scene runs with device name, time, and success.
  Text you typed is never stored. Master token can clear it.

The standalone guide lives on the bottom bar as **Help**. It opens as a popup
with setup, no-Rex behavior, a connection checklist, and everyday tips.

`GET /actions` includes `scenes` with `step_names` and a `custom` flag.
`GET /now-playing` powers the Media card with state, title, artist, album,
position, and duration; `/audio-outputs` powers Sound, `/system-info` powers
System (including CPU cores, volume, and mute), and `/clipboard` powers Clips.
New phones get a full-screen Home Screen shortcut through
`core/manifest.webmanifest` plus the Apple mobile web-app meta tags; `core/sw.js`
adds an offline shell where the browser allows service workers (HTTPS/localhost).

---

## Add your own buttons

### Installed apps

**⋯ → Add or remove apps** scans standard app folders, verifies `/usr/bin/open -Ra`,
partial matching, one exact auto-resolve; optional label/tab/icon; saved
`.state/custom-apps.json`; fixed `open -a`; no shell; remove same screen;
unknown/uninstalled apps fail.

### Custom scripts

**⋯ → Manage scripts** or `~/.macside/scripts/`. `.sh` and `.py`; valid files
become `script_*`; reload on panel reload/`/actions`/`/action`, **Refresh scripts**,
save/delete;
deleted not callable; no restart. Symlinks, non-files, invalid/unreadable names
ignored; `config.json` not a script. `~/.macside` outside app; updates don't
overwrite.

Phone can create/edit/delete; two-tap **Delete → Confirm?**; optional label,
group, icon, note, timeout 1–300 default 60, confirm. Filename stem 1–64 chars,
starts alphanumeric, only letters/numbers/space/`.`/`_`/`-`, ends `.sh`/`.py`;
no `/`, `\\`, `..`, hidden names/path. Body ≤16 KB UTF-8; HTTP ≤128 KB; atomic;
refuses symlink; `0600`, folder `0700`. Fixed `/bin/zsh file.sh` or
`/usr/bin/python3 file.py`; `.sh` needn't be executable; no shell interpolation;
**no phone input passed to scripts**. Optional `config.json` per filename
(`label`, `group`, `icon`, `note`, `timeout`, `confirm`; defaults generated
label, `Scripts`, `⚡️`, note, 60, false; `0600`). Collisions disambiguated;
cannot override built-ins.

**Warning:** adding, editing, and deleting scripts (`POST /scripts` and
`POST /scripts/delete`) requires the master token (admin), not just an approved
device. `GET /scripts` only requires normal auth. Scripts still run as your
macOS user with no sandbox, so keep the master token private; approved phones can
still use normal whitelisted buttons. Revoke phones you no longer trust.

### Run in Terminal

The `>_` button at the top right of the panel opens **Run in Terminal**. It is
hidden unless Terminal access is enabled on the Mac.

- **Saved scripts** from Settings → Scripts appear as a list. Any approved
  phone can tap **Run** to open a visible terminal on the Mac and run that saved
  script as your macOS user; managing the list needs the master token.
- **Open blank Terminal** opens a blank terminal window/tab.
- **Typed commands** require the master token (the QR/admin token), not an
  ordinary approved device. The command is encrypted in transit with
  RSA-OAEP-SHA256, confirmed on the phone, then run in a **new Rex tab** with
  `--keep-open`. If Rex is not
  installed or not connected, MacSide falls back to Ghostty → kitty → iTerm →
  Terminal.app. The command stays in the box after it runs, so **Save command as
  script** (master token) can turn it into a reusable saved script — give it a
  name and it appears under Saved scripts for any approved phone. The **Run**
  button sits on the right, beside **Open blank Terminal**.

**Off by default.** Easiest path: on the phone open **Settings → Terminal
access → Enable Run in Terminal** (master token required), read the warning, and
confirm. The `>_` button appears immediately — no restart. Use the same button
again to turn it off.

You can also enable it from the Mac with any one of:

```bash
python3 core/server.py --allow-terminal
zsh scripts/app-server.sh --allow-terminal
MACSIDE_ALLOW_TERMINAL=1 zsh scripts/launch.sh
touch "$HOME/Library/Application Support/MacSide/state/allow_terminal"
touch .state/allow_terminal
```

Those Mac-side methods need a restart; the startup output prints
`Terminal: ENABLED` when active.

**Warning:** typed commands are a remote shell. They defeat MacSide's
whitelist-only guarantee for whoever holds the master token, and run as your
Mac user with no sandbox. Command text is never written to MacSide's logs, but
it runs with your privileges. Keep the master token private; use only on a
trusted LAN. With the Rex fallback, macOS may ask once to allow controlling
Terminal.

### Edit `ACTIONS`

```python
"notes": {
    "label": "Notes", "group": "Apps", "icon": "📄",
    "cmd": ["/usr/bin/open", "-a", "Notes"], "done": "Opened Notes.",
    "confirm": True, "timeout": 60, "show_output": True,
    "input": {"label": "What to type", "target": "stdin", "multiline": True},
},
```

`cmd` fixed argv, `shell=False`, no pipes/redirects/expansion/shell string.
Required non-empty `label`, `group`, non-empty string `cmd`. Optional `icon`,
`note`, `confirm`, `confirm_text`, `confirm_ok`, positive `timeout` default 20,
`done`, `show_output`, `input`. `input.target` `stdin`/`arg`; phone text ≤4000,
non-empty; one argv item; never shell; `secret` needs encrypted value. `{home}`,
`{app}`, `{ts}` placeholders. Tab order first appearance; button order block
unless layout. Source comments include app/URL/Shortcut/AppleScript/script/text
examples. Success output ≤4000; error ≤1500. Validate:

```bash
python3 -m py_compile core/server.py
PYTHONPATH=core python3 -c "import server; print(server.validate_actions(server.ACTIONS))"
```

`ACTIONS` edits need server restart; `panel.html`, `panel.css`, and `panel.js`
only need a reload; scripts/apps/layout don't.

---

## Security

**Trusted LAN only; no HTTPS; don't port-forward.** Fixed argv, no shell from
phone, no arbitrary file server. Approved phones can run normal whitelisted
buttons; admin-only actions (`unlock`, `shutdown`, `restart`, `sleep`,
`empty_trash`, `screenshot`, `clipboard_get`) and script management require the
master token. Phone-made scenes only chain existing no-input buttons and cannot
include admin-only actions. Trusted custom scripts/actions are **not sandboxed**
and run as your macOS user. Keep the app state folder, `.state` for terminal use,
token, QR, screenshots, saved clips, custom scenes, scripts, and backup files
private. Clip notes are plain text on the Mac: never store passwords or codes
there. Backups exclude the token and device approvals. Firewall/local-network
allow server.

### Auth

- Master token random URL-safe 12 bytes ~96 bits; app state folder (or
  `.state/token` for terminal use) `0600`, parent `0700`; `MACSIDE_TOKEN`;
  `--token` testing; `--new-token`; `--print-token`. Setup links use only the
  `#t=` fragment; `?t=<token>` is no longer accepted. Token is not sent with the
  page request; access logs suppress it and terminal startup hides the raw
  token/URL, while the app's server log and displayed URL stay masked until
  **Reveal**. `--print-token` prints the token and exits. Rotation doesn't
  revoke devices. Master can approve/revoke; device cannot.
- Browser `localStorage`: master token + random 32-hex device secret + name/
  group/theme. Clearing data forgets local creds; server approval remains until
  revoked. Pending→approved; revoke removes; persisted `devices.json` in the
  app state folder (or `.state/` for terminal use); survive restarts. Pairing
  5/60s/IP; name ≤40; secret 32–64 lowercase hex.
- **Encrypted auth:** in-memory ephemeral 2048-bit RSA at startup via
  `/usr/bin/openssl`; the server refuses to start if the key cannot be generated.
  `/crypto` returns `rsa-oaep-sha256`, n,e. The phone encrypts with RSA-OAEP and
  SHA-256 (MGF1-SHA256); `X-MacSide-Auth` is the base64 ciphertext of
  `token\ntimestamp\nnonce`, and requests with encrypted secrets send
  `enc:"rsa-oaep-sha256"` in the JSON body with a matching
  `X-MacSide-Enc: rsa-oaep-sha256` header, which is validated. If encryption is
  unavailable the phone panel shows an error and fails closed — there is no
  silent cleartext Bearer fallback. The native Mac app also uses encrypted auth
  for admin calls. Timestamp ±120s; one-time nonce 300s; restart invalidates
  key; one retry. Sniffer can't reuse token. **Not HTTPS;
  Mac can decrypt; trusted LAN.** Unlock password and typed terminal commands
  are separately encrypted the same way; the password is never saved.
- **Plain Bearer for CLI/older integrations:**
  `Authorization: Bearer <TOKEN_OR_DEVICE_SECRET>` is accepted only when the
  caller adds an explicit `X-MacSide-CLI: 1` header or connects from loopback.
  A phone panel cannot silently downgrade to it; admin needs master.
- Wrong auth 5/60s →60s block; pending 403; non-admin 403; unknown 404; 429.
  Same-origin Origin or absent; no CORS; preflight 405. Optional IPv4
  `--allow-ip`; loopback+bind auto; otherwise 403. CSP, no frame, no-referrer,
  no-store, nosniff. `.state` and the app state folder are Git-ignored; no
  secrets committed.

### Runtime state

Native app: `~/Library/Application Support/MacSide/state/` holds `token`,
`devices.json`, `custom-apps.json`, `layout.json`, `activity.json`,
`clipboard.json`, `custom-scenes.json`, `screenshot.png`, and update markers.
Terminal use keeps the same files in `./.state/`; `panel-qr.png` and
`release-etag` are written there when needed. Both are private and untouched by
app updates. Automatic backups live in `~/.macside/backup.json` and
`~/.macside/backups/`. `.gitignore` also excludes `.DS_Store`, `__pycache__`,
`*.py[cod]`, `*.pyo`, `*.log`, `*.bak`, `MacSide.zip`. `screenshot.png` can be
sensitive; delete it. Scripts live in `~/.macside/scripts`, not in `.state` or
the app update area.

---

## HTTP API

Unauthenticated: `GET /`, `/index.html`, `/panel.html`, `/panel.css`,
`/panel.js`, `/logo.png`, `/Logo.png`, `/manifest.webmanifest`, `/sw.js`,
`/favicon.ico`, `/health`, `/crypto`, `/pair/status`, `POST /pair/request`.
Others auth; **admin** master. Phone requests use
RSA-OAEP-SHA256 encrypted auth (`X-MacSide-Auth`, plus `X-MacSide-Enc` on
encrypted secrets); plain Bearer from a CLI needs `X-MacSide-CLI: 1` or loopback.
`POST` JSON object; chunked 411; Content-Length ≤128 KB (≤2 MB for
`/backup/restore`); malformed 400; oversized 413; `OPTIONS` 405. Handled action
results HTTP200 with `ok`. Panel assets are fixed files only; no arbitrary file
server.

| Method | Path | Purpose |
|---|---|---|
| `GET` | `/status` | online, volume, muted, battery, charging |
| `GET` | `/now-playing` | Spotify/Music state, title, artist, album, position, duration |
| `GET` | `/audio-outputs` | current output + exact output names |
| `GET` | `/system-info` | CPU cores/load, memory, disk, uptime, IP, volume, mute, battery |
| `GET` | `/clipboard` | saved phone clips (newest first) |
| `POST` | `/clipboard` | `{text}` save clip, max 10 × 2000 chars |
| `POST` | `/clipboard/delete` | `{id}` remove one clip |
| `POST` | `/clipboard/clear` | **admin** clear all clips |
| `GET` | `/backup` | current backup, timestamp, and older snapshots |
| `POST` | `/backup/restore` | **admin** restore `{source:"auto"\|"history"\|"previous",name?}` or `{backup:{...}}` |
| `GET` | `/actions` | role, crypto, groups, actions, scenes, layout; reload scripts |
| `POST` | `/action/<name>` | `{text?}`; secret `enc:"rsa-oaep-sha256"`; admin required for `unlock`, `sleep`, `shutdown`, `restart`, `empty_trash`, `screenshot`, `clipboard_get` |
| `POST` | `/scene/<name>` | run a whitelisted scene with no admin-only steps; stops on first failure |
| `POST` | `/scene/save` | `{name,label,icon,note,steps}` save/update a phone-made scene |
| `POST` | `/scene/delete` | `{name}` delete a phone-made scene (built-ins refused) |
| `GET` | `/activity` | last 100 runs (no typed text) |
| `POST` | `/activity/clear` | **admin** clear history |
| `GET` | `/installed-apps` | installed apps |
| `GET/POST` | `/custom-apps` | list / add verified app |
| `POST` | `/custom-apps/delete` | remove `custom_*` |
| `GET/POST` | `/scripts` | list with normal auth; save requires **admin** |
| `POST` | `/scripts/delete` | **admin** remove script + metadata |
| `POST` | `/terminal` | `{mode:"blank"\|"saved",name?}` or `{mode:"command",text,enc}`; command mode is **admin** and requires terminal access |
| `POST` | `/terminal/enable` | **admin** `{enabled:true\|false}` |
| `POST` | `/terminal/save` | **admin** save last encrypted command as a script |
| `POST` | `/layout` | `order`, `hidden`, `pinned` |
| `POST` | `/reset` | **admin** back up, then clear custom content and reset layout |
| `GET` | `/devices` | **admin** pending+approved |
| `POST` | `/pair/approve`, `/pair/deny`, `/pair/revoke` | **admin** `{secret}` (+`name?`) |
| `GET` | `/screenshot/image` | **admin** staged PNG |
| `POST` | `/screenshot/copy`, `/screenshot/save`, `/screenshot/delete` | **admin** screenshot choices |

`/pair/status` unknown/pending/approved; `/pair/request` `{secret,name}`;
admin endpoints `POST`; running a scene and screenshot copy/save/delete,
activity clear, and clipboard clear accept `POST` `{}`. `/scene/save` and
`/scene/delete` need their named JSON fields. Admin-only buttons are refused for
approved devices, and scenes cannot chain them. For CLI/older integrations,
plain `Authorization: Bearer <TOKEN_OR_DEVICE_SECRET>` must include
`X-MacSide-CLI: 1` or come from loopback; `?t=<token>` setup links are rejected.

---

## Permissions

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

---

## Updates and releases

The app's **Updates** tab checks the GitHub releases API, can install
automatically at launch, and stages a full app replacement for the next launch.
State lives outside the bundle, so tokens and device approvals survive. The
manual path `update.command`/`zsh scripts/update.sh` still works: offline never
blocks, clean Git checkouts fast-forward (`git pull --ff-only`), and ZIP installs
check ETag, download `MacSide.zip`, reject symlink/path-traversal ZIP entries,
verify the Developer ID signature and notarization against the expected Team ID
in `MACSIDE_TEAM_ID`, preserve `.state`, replace runtime files/scripts/app, and
save `release-etag`. A failed check stops the update before anything is
replaced. Overrides: `MACSIDE_UPDATE_API`, `MACSIDE_RELEASE_URL`,
`MACSIDE_TEAM_ID`, `MACSIDE_MANIFEST_URL` (HTTPS SHA-256 manifest),
`MACSIDE_TOKEN`, `MACSIDE_PORT`, `MACSIDE_STATE_DIR`,
`MACSIDE_SKIP_APP_BUILD` (also accepts `MACSIDE_SKIP_LAUNCHER_BUILD`).

Tagged releases publish **MacSide.dmg** (recommended, single drag-to-Applications
app), **MacSide.zip** (scriptable full layout), and **SHA256SUMS**. The DMG
contains only `MacSide.app` and an Applications shortcut. `.github/workflows/release.yml`
builds on `v*` tags via `scripts/make-release.sh` and `scripts/make-dmg.sh` with
`MACSIDE_ALLOW_UNSIGNED=1`, so releases can be published without an Apple
Developer account. Verify downloads with `SHA256SUMS`. `curl` downloads avoid
browser quarantine; browser-downloaded apps may need a one-time `xattr -dr
com.apple.quarantine /Applications/MacSide.app` or right-click → Open.

For signed/notarized distribution, provide Apple credentials and run
`scripts/sign-and-notarize.sh`; in-app auto-updates enforce signature/Team ID
verification when `MACSIDE_TEAM_ID` is configured.

---

## Commands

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

---

## Project files

```
MacSide/
├── MacSide.app/          # native control center (window, QR, devices, updates)
│   └── Contents/Resources/MacSide/  # full bundled runtime
│       ├── core/         # server + phone panel + app source
│       ├── scripts/      # runtime helpers
│       └── README.md, TLDR.md, INSTALL.md, INSTALL.txt, Brewfile
├── scripts/              # runtime helpers + launch/update/build scripts
├── start.command         # optional double-click starter
├── update.command        # manual updater
├── Brewfile              # run it to install optional Homebrew helpers
├── install-helpers.command # Finder double-click wrapper for Brewfile
├── README.md             # full guide, shown on GitHub
├── TLDR.md               # short quickstart
├── INSTALL.md            # pretty install guide
├── INSTALL.txt           # plain-language release instructions
└── core/                 # runtime files, in one folder
    ├── server.py         # server + ACTIONS + auth
    ├── panel.html        # phone UI markup
    ├── panel.css         # phone UI styles
    ├── panel.js          # phone UI behavior
    ├── Logo.png          # brand mark served to the phone panel; app icon source
    ├── app/              # MacSideApp.m source (build-time only)
    ├── launcher/         # legacy launcher source (build-time only)
    └── LICENSE
```

Native app state lives in `~/Library/Application Support/MacSide/state/`;
terminal use generates `.state/` at the top level. Your own scripts stay in
`~/.macside/scripts/`, so updates never touch them. The repo also has
`.github/workflows/release.yml` and `.gitignore`. Runtime helpers use macOS
tools only; no third-party Python.

---

## Limitations

macOS only; no Windows; no remote desktop/second-display; no HTTPS; trusted
LAN; no sandbox; no arbitrary shell/file access through panel; trusted scripts
run as user; phone needs network; macOS apps/permissions/helpers required;
Sleep/Restart/Shut down reachability; Wi-Fi drop; user-added commands are trust
boundary.

---

## License

MIT. See [LICENSE](core/LICENSE).

---

© 2026 Blazey485 · Created by @Blazey485 · AI-assisted development · Discord: blaz3y__
MIT License · No cloud, no tracking, no phone app · Runs only on your trusted LAN.
