# PhoneSide

A local, whitelist-only control panel for macOS, driven from a phone browser.
The Mac runs a small HTTP server; the phone opens one page of large buttons. Each
button runs one predefined action: open an app, take a screenshot, read the
clipboard, control volume/media or Spaces, lock or unlock the Mac, and more.

No phone app, no cloud service, no third-party Python packages.

**New here?** See the [TL;DR quickstart](TLDR.md).

## One-line download (macOS)

```bash
curl -fL https://github.com/Blazey485/Digital-Stream-Deck/releases/download/v1.0.7/PhoneSide.zip -o PhoneSide.zip && unzip -q PhoneSide.zip && cd PhoneSide && open PhoneSide.app
```

`curl` does not set macOS's quarantine flag, so this avoids the "might be
malware" Gatekeeper warning. From a clone instead:

```bash
git clone <your-repository-url> PhoneSide
cd PhoneSide
brew bundle --file Brewfile   # optional: install all helpers
python3 server.py
```

Double-clicking `PhoneSide.app` starts the server in a **Superlogical Rex** tab
and shows the URL/QR there. Rex is PhoneSide's main test terminal, **not a
requirement** — `server.py` runs in any terminal. See [Other terminals](#other-terminals).

### Other terminals

In any terminal:

```bash
cd /path/to/PhoneSide
zsh scripts/launch.sh   # update check, permission prompts, then server.py
# or: python3 server.py
```

To open straight into a specific terminal on macOS:

```bash
# iTerm2
osascript -e 'tell application "iTerm" to create window with default profile command "cd /path/to/PhoneSide && /bin/zsh scripts/launch.sh"'

# kitty
kitty -d /path/to/PhoneSide /bin/zsh -c 'zsh scripts/launch.sh; exec zsh'

# Ghostty
open -na /Applications/Ghostty.app --args --working-directory=/path/to/PhoneSide -e /bin/zsh -c 'zsh scripts/launch.sh; exec zsh'
```

Only one process can bind port `47829`. Stop the running one (Ctrl+C) or use
`python3 server.py --port 47830`. A new port means a new URL/QR to scan. Nothing
needs uninstalling or changing in Rex.

The bundled launcher is compiled because `/usr/bin/python3` is an Xcode shim that
fails when Finder launches a script directly. `start.command` is a fallback that
simply opens `PhoneSide.app` (or runs `launch.sh` in Terminal if the app is
missing). Optional Rex **Remote Control** (`Settings > General`) only lets the
launcher select the PhoneSide session for you; without it, use **Change
Session…** or just read the URL in your own terminal.

## macOS security warning

A browser-downloaded ZIP is quarantined. Until a release is Developer ID signed
and notarized, Finder may refuse to open the app. Use the `curl` command above,
or clear the flag once:

```bash
xattr -dr com.apple.quarantine /path/to/PhoneSide
```

## Requirements

- macOS, Python 3.9+ (`/usr/bin/python3` is fine).
- A phone on the same trusted LAN with a modern browser.
- Optional Homebrew helpers: `brew bundle --file Brewfile` installs `blueutil`
  (Bluetooth), `switchaudio-osx` (audio output), and `qrencode` (terminal QR).
  Everything else uses built-in macOS tools; `brew bundle check --file Brewfile`
  verifies the install.

## What the panel does

- Big, portrait-first buttons in tabs, with a quick bar that stays visible.
- **Lock, Wake, Unlock, Prev/Next space, Wi-Fi, Bluetooth, Sleep** are pinned by
  default. **Arrange buttons (☰)** reorders, pins (up to 12), hides, and restores;
  the layout is saved on the Mac and shared by all devices.
- Tap **i** on any button for its note, favorite/pin, or hide it. Destructive
  buttons (Wi-Fi, Sleep, Empty trash, Privacy mode, Restart, Shut down) ask first
  with a red confirm button.
- **Wake** only turns on the display. **Unlock** asks for your login password
  once, encrypts it in the browser, types it at the lock screen, and refuses if
  the Mac is already unlocked. The password is never saved.
- Live chips show reachability, volume, mute, and battery (polled every 3s,
  cached 2.5s). **Filter** searches every tab; **◐** cycles Standard/OLED/
  contrast themes (saved per phone).
- **Screenshot** stages a PNG and offers copy to Mac clipboard, save to
  Downloads, show on phone, or delete.
- Wi-Fi toggle is remote-safe: if Wi-Fi is the only link it goes away for about
  45s and restores itself. Sleep/Restart/Shut down end the server session;
  Privacy mode deliberately leaves Wi-Fi on.

## Built-in actions

The shipped `ACTIONS` block has **37 buttons in five tabs**:

- **Apps** — VSCodium, Spotify, Discord, Firefox, Terminal (activates the first
  available terminal: Rex, kitty, Ghostty, iTerm, then Terminal.app).
- **System** — System Settings, Lock, Wake, Unlock, Wi-Fi, Bluetooth, dark/light
  mode, brightness, battery status, LAN IP, screenshot, Sleep, Empty trash,
  Eject disks, Privacy mode, Restart, Shut down.
- **Spaces** — Previous space, Next space, Mission Control. These use macOS's
  built-in **Move left/right a space** shortcuts (Ctrl+Left/Right by default).
  If you changed them, update them in System Settings → Keyboard Shortcuts →
  Mission Control.
- **Media** — play/pause, next/previous track, volume, mute, next audio output,
  audio output list.
- **Clipboard** — show clipboard text, copy typed text to the Mac.

Accessibility permission is needed for Lock, Unlock, brightness, and Space
switching. Power-key buttons confirm before running.

## Make it yours

### Apps and scripts from the phone

- **+** adds installed apps as buttons. The server verifies each app with
  `open -Ra` before saving; label, tab, and icon can be overridden. Saved in
  `.state/custom-apps.json`.
- **⌘** opens the script manager: write, edit, and delete `.sh` or `.py` scripts
  on the phone, with optional label, tab, icon, note, timeout (1–300s), and
  confirmation. Filenames are validated (no paths or `..`), bodies are capped at
  16 KB, symlinks are refused, and files are written atomically with private
  permissions. Scripts run immediately with `/bin/zsh` or `/usr/bin/python3`.
  **Any approved device can rewrite a script**, which means arbitrary code as
  your macOS user — only approve phones you trust.
- Scripts can also be placed on the Mac in `~/.phoneside/scripts/`; each becomes
  a button after a panel reload (or tap **Reload scripts**). An optional
  `config.json` in that folder sets `label`, `group`, `icon`, `note`, `confirm`,
  and `timeout`. Deleted files stop being callable.

### Edit the whitelist

Edit the `ACTIONS` dict in `server.py`, restart the server, then reload the page.
Tab order follows first appearance of a group; button order follows block order
unless a phone-saved layout overrides it.

```python
"notes": {
    "label": "Notes",
    "group": "Apps",
    "icon": "\U0001f4c4",
    "cmd": ["/usr/bin/open", "-a", "Notes"],
    "done": "Opened Notes.",
    "confirm": True,          # optional
    "timeout": 60,            # optional, seconds
    "show_output": True,      # optional
    "input": {                # optional: phone text -> stdin or one argv item
        "label": "What to type",
        "placeholder": "...",
        "target": "stdin",    # "stdin" or "arg"
        "multiline": True,
    },
},
```

`cmd` is always a fixed argv list with `shell=False`: no pipes, redirects, or
shell expansion. Phone text is capped at 4,000 characters and goes to stdin or
one argv item, never into a shell string. Placeholders: `{home}`, `{app}` (the
folder containing `server.py`), `{ts}` (timestamp).

Validate before restarting:

```bash
python3 -m py_compile server.py
python3 -c "import server; print(server.validate_actions(server.ACTIONS))"
```

### Updates

On launch, `launch.sh` checks for updates: a clean Git checkout fast-forwards;
a ZIP install fetches the newest release ZIP and preserves `.state/`. Local
edits and offline runs are skipped, never overwritten.

## Security

PhoneSide is for a **trusted LAN**, not the internet.

- **Token = control.** Keep the terminal output, token, and QR private. The
  setup URL uses a `#t=` fragment so browsers never send the token in the page
  request; old `?t=` links still work.
- **No HTTPS, but encrypted credentials.** The phone fetches an ephemeral RSA
  public key and encrypts the token plus a timestamp and one-time nonce on every
  request, so a sniffer sees no reusable token and cannot replay a capture.
  The Unlock password uses the same encryption and is never stored. Plain
  Bearer auth remains for command-line clients; the phone never sends it.
- **Device approval.** A new phone requests access and must be approved from the
  master-token panel (⚙); approvals persist until revoked. The device secret
  lives in that browser's `localStorage`. The master token can approve devices;
  a device secret cannot. Pairing is rate-limited to five requests/minute/IP.
- **Whitelist only.** `ACTIONS`, custom apps, and `~/.phoneside/scripts` are the
  entire capability set, all running with your user's privileges.
- **Hardening.** LAN-IP binding by default, five wrong tokens per 60s blocks an
  IP for 60s, cross-origin requests and CORS preflights are refused, CSP and
  clickjacking headers are set, and optional `--allow-ip` restricts sources.
- **Rotate a leaked token:** `python3 server.py --new-token`, then scan the new
  QR. Approved device secrets are separate and keep working.
- **Never commit `.state/`** — it holds the token, QR, and saved settings.

## Commands

```bash
python3 server.py                    # start (default port 47829)
python3 server.py --port 47830       # different port
python3 server.py --host 127.0.0.1   # local testing only
python3 server.py --new-token        # rotate token, then start
python3 server.py --print-token      # print token and exit
python3 server.py --allow-ip 192.168.1.50
python3 server.py --allow-ip 192.168.1.50,192.168.1.51
ipconfig getifaddr en0               # find the Mac's LAN IP
```

With `qrencode` installed, startup prints a terminal QR and writes
`.state/panel-qr.png`; otherwise it prints the URL and token only.

### Endpoints

| Method | Path | Purpose |
|---|---|---|
| `GET` | `/`, `/health`, `/crypto` | Panel, health check, public RSA key |
| `GET` | `/status`, `/actions` | Status and button list (authenticated) |
| `POST` | `/action/<name>` | Run one whitelisted action |
| `GET`/`POST` | `/pair/status`, `/pair/request` | Pairing state and request |
| `GET`/`POST` | `/devices`, `/pair/approve`, `/pair/deny`, `/pair/revoke` | Admin pairing |
| `GET`/`POST` | `/custom-apps`, `/custom-apps/delete` | App buttons |
| `GET`/`POST` | `/scripts`, `/scripts/delete` | Phone script editor |
| `POST` | `/layout` | Saved order, pins, and hidden buttons |
| `GET`/`POST` | `/screenshot/image`, `/screenshot/copy`, `/screenshot/save`, `/screenshot/delete` | Screenshot staging |

### Permissions

Grant these to the terminal running the server (Rex, iTerm, kitty, Ghostty,
Terminal.app); macOS grants per app, so a new terminal may prompt again.
`launch.sh` triggers the prompts at startup. If you previously clicked Don't
Allow, enable the item manually in System Settings → Privacy & Security.

| Feature | Permission / helper |
|---|---|
| Screenshot | Screen Recording |
| Lock, Unlock, brightness, Spaces | Accessibility / Automation for System Events |
| Sleep, Restart, Shut down, Empty trash, Eject disks | Automation for System Events / Finder |
| Dark/light mode, media apps, Shortcuts | Automation for those apps |
| Bluetooth toggle, Privacy mode | `blueutil` + Bluetooth permission |
| Audio output switcher | `switchaudio-osx` |
| Local access | Allow the local-network prompt; allow `python3`/Terminal through the firewall |

Do not expose the port to the public internet.

## Troubleshooting

| Symptom | Fix |
|---|---|
| Phone cannot reach Mac | Same trusted LAN? Server running? Correct IP from startup? Firewall allows `python3`/Terminal? No phone VPN or AP isolation? Check `curl http://<MAC-LAN-IP>:47829/health`. |
| `401` | Wrong/rotated token or revoked device. Rescan QR or re-pair. |
| `403` | Pending approval, `--allow-ip` block, cross-origin request, or non-admin on an admin endpoint. |
| `429` | Too many wrong tokens/pairing requests; wait a minute. |
| `404` | Unknown action; restart server and reload panel. |
| Screenshot blank | Grant Screen Recording, restart Terminal and server; reload panel and recapture. |
| Lock/Unlock/Spaces do nothing | Grant Accessibility/Automation to the terminal app. |
| Bluetooth fails | Install `blueutil`, grant Bluetooth permission, restart server. |
| Audio output fails | Install `switchaudio-osx`, restart server. |
| Status says Offline | Server stopped, Mac asleep, network changed, or device revoked. Unlock/approve and reload. |
| Clipboard shows nothing | Only text is read; recopy as plain text. |
| Wi-Fi toggle cuts the panel | Expected for ~45s if Wi-Fi is the only link; use Ethernet to keep Wi-Fi off. |
| Port in use | `lsof -nP -iTCP:47829 -sTCP:LISTEN`, then stop it or use `--port`. |
| QR will not scan | Open `.state/panel-qr.png` on the Mac, or type the URL and token. |

## Limitations

- macOS only; no remote desktop or second-display features.
- Not HTTPS; use only on a trusted LAN. The whitelist is only as safe as the
  commands you add, and approved devices can run every script in the folder.

## Project files

`server.py` (server + `ACTIONS`), `panel.html` (self-contained UI),
`scripts/` (helpers, launch/update scripts), `PhoneSide.app` and
`start.command` (optional launchers), `Brewfile`, `TLDR.md`, `LICENSE`.
Runtime state lives in `.state/` and is never committed.

## License

MIT. See [LICENSE](LICENSE).
