# Security

[← README](../README.md) · [All docs](README.md)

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

## Auth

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

## Runtime state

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
