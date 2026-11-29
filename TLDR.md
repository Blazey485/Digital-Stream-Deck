# MacSide — TL;DR

A tiny web panel on your Mac, controlled from a phone on the same Wi-Fi.

**Easiest path:** open `INSTALL.txt` from the ZIP, double-click `MacSide.app`,
then scan the QR code on the phone. No Rex required.

## 1. Download and install helpers

**Download with curl (recommended): paste this whole line in Terminal on the
Mac — do not skip it.** It uses the
[`MacSide.zip` for v1.1.0](https://github.com/Blazey485/MacSide/releases/download/v1.1.0/MacSide.zip?get=macside110),
unzips it, clears any old quarantine flag, and enters the folder:

```bash
rm -f MacSide.zip && curl -fL 'https://github.com/Blazey485/MacSide/releases/download/v1.1.0/MacSide.zip?get=macside110' -o MacSide.zip && unzip -q MacSide.zip && (xattr -dr com.apple.quarantine MacSide 2>/dev/null || true) && cd MacSide
```

This is pinned to `v1.1.0` because GitHub's `latest` redirect can be cached
and give you the older PhoneSide ZIP. Keep the quotes around the URL: in zsh,
an unquoted `?` is a wildcard and gives `no matches found`. `rm -f` matters:
`curl` does not add quarantine, but overwriting an old browser-downloaded ZIP
keeps its flag.

Or download **`MacSide.zip`** from the
[v1.1.0 release](https://github.com/Blazey485/MacSide/releases/download/v1.1.0/MacSide.zip?get=macside110)
and unzip it, or clone the repo with
`git clone https://github.com/Blazey485/MacSide.git`.

On macOS, the starter runs `Brewfile` for you when Homebrew is installed. It
adds Bluetooth switching, audio-output switching, and QR codes. If Homebrew is
missing, it skips the helpers; you can still open the printed URL, but there is
no QR code. To install them manually, run:

```bash
./Brewfile
```

or double-click `install-helpers.command` in Finder.

## 2. Start the server

Double-click **`MacSide.app`** — that's the normal launcher. MacSide is
mainly tested with **Superlogical Rex**, but it is **not Rex-only**:
`core/server.py` runs in any terminal. In Rex, turn on **Settings > General > Remote Control**
once if you want the launcher to show the MacSide session and its QR code
automatically. If Python 3.9+ is missing, the starter installs it with Homebrew
(`brew install python`) before launching.

`MacSide.app` is just a tiny launcher: it prefers Rex, replaces any old
MacSide session, checks port 47829, and runs `scripts/launch.sh` (update check,
permission prompts, then `python3 core/server.py`). **Without Rex, it falls back to
Ghostty, then kitty, then iTerm, then Terminal.app.** **`start.command`** is only
a fallback — with the app present it just opens it and hides the Terminal window
macOS briefly shows; without the app it runs the server in Terminal with no Rex
session. Prefer the app.

**Other terminals:** in iTerm, kitty, Ghostty, Terminal.app, or any shell, run
`cd /path/to/MacSide && zsh scripts/launch.sh` (or `python3 core/server.py`). Stop
the server on port 47829 first, or use `python3 core/server.py --port 47830` and
rescan the new QR. No Rex setup or uninstall needed.

If macOS says the app "might be malware", control-click `MacSide.app`, choose
**Open**, then **Open** again. The curl command above already clears old flags;
to do it yourself, run `xattr -dr com.apple.quarantine /path/to/MacSide`.
See the security notes in [README.md](README.md#security).

Or run manually:

```bash
python3 core/server.py
```

The terminal prints a URL like `http://192.168.x.x:47829/#t=<TOKEN>` and a QR
code. Approve any macOS permission popups that appear.

If Rex shows a different session, use **Change Session…** and pick **MacSide**
(the server and QR are already running in that tab). In another terminal, just
scroll to its printed URL and QR.

Each launch also updates from GitHub: a clone fast-forwards if clean, and a ZIP
download pulls the newest release ZIP. Local edits and `.state/` are never
overwritten. To update manually, double-click **`update.command`** or run
`zsh scripts/update.sh`.

## 3. Open it on the phone

Connect the phone to the same Wi-Fi/LAN, then scan the QR code or open the
printed URL. To make it a full-screen app shortcut: in iPhone Safari tap
**Share → Add to Home Screen** (Android Chrome: **⋮ → Install app**), name it
**MacSide**, and open it from the home screen. The token is saved in that
browser, so the shortcut reconnects without rescanning. If it opens to the lock
screen, paste the token from the Mac's Terminal once. The offline service worker
only registers on HTTPS/localhost; the shortcut works on plain HTTP too.

After the first approval, that browser saves a device secret. Reopening the
same saved URL reconnects on its own — **no QR rescan needed**. Scan again for
a new phone/browser, a changed LAN IP or port, or admin access (**Settings → Approve devices**
for approving and revoking devices).

## 4. Approve the phone (first time)

1. On the phone, type a device name and tap **Request access**.
2. On the Mac, open the QR-code URL and tap **Settings → Approve devices**.
3. Tap **Approve**. The phone opens by itself.

Approved phones stay approved until you **Revoke** them.

## 5. Use the panel

- Big tiles run one predefined action. Small **i** badges explain a button before
  you tap **Run**, and can **Hide** it in one tap.
- The bottom bar has **Home · Actions · More · Help · Settings**. **Home** is a full
  screen with status and pinned buttons, with a **Hide pinned** button on it.
  **Actions** shows the group chips and filter. **More** keeps Scenes and
  Backup up front; the other panels are under **All panels**. **Help** opens this
  guide as a popup. **Settings** holds **More actions** (refresh scripts,
  audio outputs, clipboard, power, and other rare buttons), **View** (customize
  what this phone shows), **Manage** (devices, arrange, apps, scripts, theme),
  and **Show all buttons**. The extra buttons stay out of the grid until you turn
  that on. The **⛶** button in the top bar toggles fullscreen; the navbar hides
  there and the same button takes you back.
- **Settings → Customize view** is per phone. Choose **Only pinned + status** to see
  pinned buttons in a 3-column grid and live Mac status, using the whole screen in
  landscape. Toggle pinned buttons or status chips separately, and hide groups
  like **Apps**, **System**, or **Media**.
- **Wi-Fi, Sleep, Empty trash, Quiet + lock, Restart, Shut down** and other
  destructive buttons ask for confirmation with a red button first.
- **Send note** is a normal notification, so Do Not Disturb can hide it.
  **Force note** shows the message as a dialog that appears during Do Not Disturb;
  it takes focus briefly and closes after 10 seconds.
- **Wake Mac** turns on the display without bypassing the lock screen.
  **Unlock Mac** asks for your login password once, encrypts it in the browser,
  and types it at the lock screen. It is never saved and is refused if already
  unlocked; a passive Wi-Fi sniffer sees ciphertext, not the password. **Only use
  Unlock on a secure, trusted Wi-Fi network.**
- **Previous / Next space** and **Mission Control** are in the Spaces group, and
  can be pinned to Home from their **i** badges.
- **Lock / Wi-Fi / Bluetooth / Sleep** are pinned on Home by default.
- The token is encrypted before the phone sends it, so a Wi-Fi sniffer cannot
  reuse it; each request also has a one-time nonce.
- Tap a button's **i** badge to run it, favorite/pin it to Home, hide it, or
  cancel. **Settings → Arrange buttons** reorders, pins, hides, or restores
  buttons too. Layout is shared and saved.
- **Settings → Add or remove apps** adds installed apps as buttons. Drop `.sh` or `.py`
  files into `~/.macside/scripts` for your own script buttons; reload to pick
  them up.
- **Settings → Manage scripts** writes, edits, and deletes `.sh`/`.py` scripts right on
  the phone, with optional label, tab, icon, note, timeout, and confirm. Any
  approved device can do this, so only approve phones you trust.
- The **>_** button at the top right opens **Run in Terminal**. It runs saved scripts
  in a new Rex tab (falling back to Ghostty, kitty, iTerm, then Terminal.app).
  Typing a command is allowed only with the master token; **Run** sits beside
  **Open blank Terminal**, and **Save command as script** turns the last command
  into a reusable button. It is hidden until you enable it in **Settings →
  Terminal access → Enable Run in Terminal** (master token), read the warning,
  and confirm — the button appears right away. You can also enable from the Mac
  with `--allow-terminal`, `MACSIDE_ALLOW_TERMINAL=1`, or an empty
  `.state/allow_terminal` file, then restart MacSide. Typed commands are a remote
  shell — only use them on a trusted LAN; see
  [README.md](README.md#run-in-terminal).
- The filter field searches every action group, including the menu-only actions. The **◐**
  button (or **Settings → Change theme**) opens a picker showing all six colors —
  Standard, OLED, Contrast, Ocean, Sunset, Forest — with a preview of each. Tap one
  to use it.
- Status chips show volume, mute, battery, and whether the Mac is reachable.
  A green dot next to "Mac online" lights up while the Mac is running. They
  refresh immediately after an action, so Mute/unmute stays in sync.
- In **Actions → Media**, **Set volume** sits right after Next/Previous track.
  Tap the now-playing card for a popup with Play/pause, Next, and Previous.
- **Choose output** shows a button for each detected device; tap one to switch.
- The bottom **More** tab keeps **Scenes** (routines built from safe buttons)
  and **Backup** (a private copy after every change) up front. **All panels**
  holds **Sound** (audio outputs and volume), **Find** (ping or a short note),
  **System** (CPU/memory/disk/uptime), **Clips** (short notes on the Mac),
  **Stats** (most-used buttons), and **History** (recent runs). Home is the
  landing page. Do not save passwords in Clips.
- The **Help** button on the bottom bar opens the setup guide as a popup.
- **Settings → Reset everything to default** is at the very bottom. It asks for
  confirmation, saves a restore point, then clears custom apps, scripts, scenes,
  clips, and your layout. Find it again in Backup.
- If you delete something by mistake, open **Backup** and tap **Restore auto
  backup**, or pick an **Earlier copy** dated just before the delete. Restoring
  replaces the current lists, so **Download backup** first if unsure. You can
  also **Import file** to bring back a JSON copy you saved earlier. Restoring
  needs the master token.

## 6. Stop or fix

- Stop the server with **Ctrl+C** in its terminal/Rex tab.
- If the phone says **Offline**, the server stopped, the Mac slept, or the
  network changed. Restart MacSide and reload the page.
- If you need the full explanations, go back to [README.md](README.md).
