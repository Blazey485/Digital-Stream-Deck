# Add your own buttons

[← README](../README.md) · [All docs](README.md)

## Installed apps

**⋯ → Add or remove apps** scans standard app folders, verifies `/usr/bin/open -Ra`,
partial matching, one exact auto-resolve; optional label/tab/icon; saved
`.state/custom-apps.json`; fixed `open -a`; no shell; remove same screen;
unknown/uninstalled apps fail.

## Custom scripts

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

## Run in Terminal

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

## Edit `ACTIONS`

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
