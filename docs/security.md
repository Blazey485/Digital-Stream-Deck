# Security

[← README](../README.md) · [All docs](README.md)

MacSide is built for a **trusted LAN only**.

- It does not use HTTPS.

- Do not forward the port.

- Do not expose it to the internet.

The server uses fixed argv and never runs a shell command from the phone. It
does not serve arbitrary files.

Approved phones can run normal whitelisted buttons.

These admin-only actions require the master token: `unlock`, `shutdown`,
`restart`, `sleep`, `empty_trash`, `screenshot`, and `clipboard_get`. Script
management needs it too.

Phone-made scenes can only chain existing no-input buttons. They cannot include
admin-only actions.

Trusted custom scripts and actions are **not sandboxed**. They run as your macOS
user.

Keep these private:

- the app state folder, and `.state` for terminal use

- the token and the QR code

- screenshots and saved clips

- custom scenes, scripts, and backup files

Clip notes are plain text on the Mac. Never store passwords or codes there.

File transfers: phone uploads (`/file`) are saved to `~/Downloads/sent from phone/` (10 MB max, sanitized names). Mac→phone transfers are staged as tokenized files with a short TTL, require auth, and are cleared after download.

Backups exclude the token and device approvals. Allow the server through the
firewall and local-network settings.

## Auth

### The master token

The master token is random and URL-safe, made from 12 bytes, or about 96 bits.

It lives in the app state folder, or in `.state/token` for terminal use. The file
is `0600` and its parent folder is `0700`.

You can supply it with `MACSIDE_TOKEN`.

These flags are for testing and maintenance:

- `--token` — pass a token directly. Testing only.

- `--new-token` — rotate the token, then start.

- `--print-token` — print the token and exit.

Setup links use only the `#t=` fragment. `?t=<token>` is no longer accepted.

The token is not sent with the page request. Access logs suppress it, and
terminal startup hides the raw token and URL.

The app's server log and displayed URL stay masked until you press **Reveal**.

Rotation does not revoke devices.

The master token can approve and revoke devices. A device token cannot.

### The phone browser

The browser's `localStorage` holds the master token, a random 32-hex device
secret, and the device name, group, and theme.

Clearing browser data forgets the local credentials, but the server approval
stays until you revoke it.

Scanning the QR code sends a pairing request automatically, but it is never
approved automatically. The Mac asks for confirmation (or shows the pending row
in **Devices**), and the phone waits until you approve it. The QR token is only
used for that request; the phone then keeps its own device secret.

A device moves from pending to approved, and revoking removes it. Approved
devices are saved in `devices.json`, in the app state folder or `.state/` for
terminal use, and survive restarts.

Pairing attempts are limited to 5 per 60 seconds per IP. Names are at most 40
characters. The device secret is 32–64 lowercase hex characters.

### Encrypted auth

At startup the server makes an in-memory, ephemeral 2048-bit RSA key through
`/usr/bin/openssl`. If the key cannot be generated, the server refuses to start.

`/crypto` returns `rsa-oaep-sha256` along with `n` and `e`.

The phone encrypts with RSA-OAEP and SHA-256 (MGF1-SHA256).

`X-MacSide-Auth` carries the base64 ciphertext of `token\ntimestamp\nnonce`.

Requests that include encrypted secrets also send `enc:"rsa-oaep-sha256"` in the
JSON body, with a matching `X-MacSide-Enc: rsa-oaep-sha256` header, which is
validated.

If encryption is unavailable, the phone panel shows an error and fails closed.
There is no silent cleartext Bearer fallback.

The native Mac app also uses encrypted auth for admin calls.

Timestamps are valid for ±120 seconds, and a nonce is single-use for 300
seconds. A server restart invalidates the key, and the client retries once.

Someone sniffing the network cannot reuse the token. **This is still not HTTPS,
though: the Mac can decrypt everything, so keep it on a trusted LAN.**

The Unlock password and typed terminal commands are encrypted the same way. The
password is never saved.

### Plain Bearer for CLI and older integrations

`Authorization: Bearer <TOKEN_OR_DEVICE_SECRET>` is accepted only when the caller
also sends an explicit `X-MacSide-CLI: 1` header, or connects from loopback.

A phone panel cannot silently downgrade to this. Admin calls still need the
master token.

### Rejections and headers

- Five wrong auth attempts in 60 seconds trigger a 60-second block.

- A pending device gets `403`.

- A non-admin call gets `403`.

- An unknown route gets `404`.

- Rate-limited calls get `429`.

Requests must be same-origin or have no `Origin` header. There is no CORS, and
preflight gets `405`.

Optional IPv4 allowlisting uses `--allow-ip`. Loopback plus bind is allowed
automatically. Anything else gets `403`.

Live API responses set CSP, `no-frame`, `no-referrer`, `no-store`, and `nosniff`
headers. Static panel assets use `no-cache` with an ETag and may be gzipped, so
the browser revalidates cheaply instead of downloading them again.

`.state` and the app state folder are Git-ignored, and no secrets are committed.

## Runtime state

The native app stores state in
`~/Library/Application Support/MacSide/state/`. It holds:

- `token`

- `devices.json`

- `custom-apps.json`

- `layout.json`

- `activity.json`

- `clipboard.json`

- `custom-scenes.json`

- `screenshot.png`

- update markers

Terminal use keeps the same files in `./.state/`. `panel-qr.png` and
`release-etag` are written there when needed.

Both locations are private and are never touched by app updates.

Automatic backups live in `~/.macside/backup.json` and `~/.macside/backups/`.

`.gitignore` also excludes:

- `.DS_Store`

- `__pycache__`

- `*.py[cod]`, `*.pyo`, `*.log`, `*.bak`

- `MacSide.zip`

`screenshot.png` can contain sensitive content. Delete it when you are done.

Scripts live in `~/.macside/scripts`, not in `.state` or the app update area.
