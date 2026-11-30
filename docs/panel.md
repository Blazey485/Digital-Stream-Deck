# Using the panel

[← README](../README.md) · [All docs](README.md)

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

## Built-in actions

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

## Extra pages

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
