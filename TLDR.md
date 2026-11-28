# PhoneSide — TL;DR

A tiny web panel on your Mac, controlled from a phone on the same Wi-Fi.

## 1. Install once (optional but recommended)

```bash
cd PhoneSide
brew bundle --file Brewfile
```

This installs all optional helpers: Bluetooth switching, audio-output switching,
and QR codes. Skip it if you do not use Homebrew; the rest still works.

## 2. Start the server

Double-click **`PhoneSide.app`** or **`start.command`**. In Rex, turn on
**Settings > General > Remote Control** once; that lets the launcher show the
PhoneSide session and its QR code automatically. `start.command` hides the
Terminal window it briefly opens, with no confirmation prompt.

Or run manually:

```bash
python3 server.py
```

The terminal prints a URL like `http://192.168.x.x:47829/?t=<TOKEN>` and a QR
code. Approve any macOS permission popups that appear.

## 3. Open it on the phone

Connect the phone to the same Wi-Fi/LAN, then scan the QR code or open the
printed URL. Bookmark it or add it to the home screen.

## 4. Approve the phone (first time)

1. On the phone, type a device name and tap **Request access**.
2. On the Mac, open the QR-code URL and tap the **gear** button in the panel.
3. Tap **Approve**. The phone opens by itself.

Approved phones stay approved until you **Revoke** them.

## 5. Use the panel

- Big tiles run one predefined action. Small **i** badges explain a button before
  you tap **Run**, and can **Hide** it in one tap.
- **Lock / Wi-Fi / Bluetooth / Sleep** live in the top quick bar by default.
- **☰** reorders, pins, hides, or restores buttons. Layout is shared and saved.
- **+** adds installed apps as buttons.
- The filter field searches every tab. The **◐** button switches Standard / OLED
  / high-contrast theme.
- Status chips show volume, mute, battery, and whether the Mac is reachable.

## 6. Stop or fix

- Stop the server with **Ctrl+C** in its terminal/Rex tab.
- If the phone says **Offline**, the server stopped, the Mac slept, or the
  network changed. Restart PhoneSide and reload the page.
- If you need the full explanations, go back to [README.md](README.md).
