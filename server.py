#!/usr/bin/env python3
"""
PhoneSide - a tiny, whitelist-only control panel for your Mac.

The phone only needs a browser. This server can run ONLY the actions listed
in ACTIONS below. There is no shell, no arbitrary command input, and no file
server. It binds to one LAN IP and requires a bearer token.

Run:
    python3 server.py

Useful:
    python3 server.py --new-token       rotate the token, then start
    python3 server.py --print-token     print the current token, then exit
    python3 server.py --host 127.0.0.1  local test only (phone cannot reach it)
    python3 server.py --port 8788

Everything you can change is in the ACTIONS block. Restart after editing.
"""

import argparse
import errno
import hmac
import ipaddress
import json
import os
import secrets
import shutil
import socket
import subprocess
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import unquote, urlparse

APP_DIR = Path(__file__).resolve().parent
PANEL_FILE = APP_DIR / "panel.html"
STATE_DIR = APP_DIR / ".state"
TOKEN_FILE = STATE_DIR / "token"
QR_PNG = STATE_DIR / "panel-qr.png"

DEFAULT_PORT = 8787
DEFAULT_TIMEOUT = 20
MAX_BODY_BYTES = 64 * 1024
MAX_TEXT_CHARS = 4000

# How hard it is to guess the token from another device on the LAN.
FAIL_LIMIT = 5
FAIL_WINDOW = 60
BLOCK_SECONDS = 60

# =============================================================================
# WHITELIST - the only things this server can ever run.
#
# Each action is a dict:
#   "name": {
#       "label":   "Text on the button",
#       "group":   "Tab name",
#       "icon":    "emoji",
#       "cmd":     ["/absolute/path", "arg", ...],   # argv list, NEVER a shell string
#       "confirm": True,           # optional: ask before running
#       "timeout": 60,             # optional: seconds, default 20
#       "done":    "Message shown in the panel after success",
#       "show_output": True,       # optional: return stdout to the panel
#       "input": {                 # optional: ask the panel for text
#           "label": "What to type",
#           "placeholder": "...",
#           "target": "stdin",     # "stdin" or "arg" (one argv item, never a shell)
#           "multiline": True,
#       },
#   }
#
# Placeholders usable inside cmd: {home} and {ts} (timestamp).
# Add/remove actions here, then restart the server. The panel builds its tabs
# and buttons from this dict automatically.
# =============================================================================

ACTIONS = {
    # ---------------------------------------------------------------- Apps --
    "vscode": {
        "label": "VS Code",
        "group": "Apps",
        "icon": "\U0001f9e9",
        "cmd": ["/usr/bin/open", "-a", "Visual Studio Code"],
        "done": "Opened VS Code.",
    },
    "safari": {
        "label": "Safari",
        "group": "Apps",
        "icon": "\U0001f9ed",
        "cmd": ["/usr/bin/open", "-a", "Safari"],
        "done": "Opened Safari.",
    },
    "spotify": {
        "label": "Spotify",
        "group": "Apps",
        "icon": "\U0001f3b5",
        "cmd": ["/usr/bin/open", "-a", "Spotify"],
        "done": "Opened Spotify.",
    },
    "messages": {
        "label": "Messages",
        "group": "Apps",
        "icon": "\U0001f4ac",
        "cmd": ["/usr/bin/open", "-a", "Messages"],
        "done": "Opened Messages.",
    },
    "settings": {
        "label": "System Settings",
        "group": "Apps",
        "icon": "\u2699\ufe0f",
        "cmd": ["/usr/bin/open", "-a", "System Settings"],
        "done": "Opened System Settings.",
    },

    # ----------------------------------------------------------------- Web --
    "github": {
        "label": "GitHub",
        "group": "Web",
        "icon": "\U0001f419",
        "cmd": ["/usr/bin/open", "https://github.com"],
        "done": "Opened GitHub in the default browser.",
    },
    "youtube": {
        "label": "YouTube",
        "group": "Web",
        "icon": "\u25b6\ufe0f",
        "cmd": ["/usr/bin/open", "https://www.youtube.com"],
        "done": "Opened YouTube in the default browser.",
    },

    # ----------------------------------------------------------------- Mac --
    "screenshot": {
        "label": "Screenshot",
        "group": "Mac",
        "icon": "\U0001f4f8",
        "cmd": ["/usr/sbin/screencapture", "-x", "{home}/Desktop/shot-{ts}.png"],
        "done": "Screenshot saved to ~/Desktop.",
    },
    "clipboard_read": {
        "label": "Read clipboard",
        "group": "Mac",
        "icon": "\U0001f4cb",
        "cmd": ["/usr/bin/pbpaste"],
        "show_output": True,
        "done": "Read the Mac clipboard.",
    },
    "clipboard_write": {
        "label": "Copy text",
        "group": "Mac",
        "icon": "\U0001f4dd",
        "cmd": ["/usr/bin/pbcopy"],
        "input": {
            "label": "Text to copy to the Mac clipboard",
            "placeholder": "Type or paste text here...",
            "target": "stdin",
            "multiline": True,
        },
        "done": "Copied to the Mac clipboard.",
    },
    "speak": {
        "label": "Speak",
        "group": "Mac",
        "icon": "\U0001f50a",
        "cmd": ["/usr/bin/say", "-f", "/dev/stdin"],
        "input": {
            "label": "Text to speak on the Mac",
            "placeholder": "Hello from PhoneSide",
            "target": "stdin",
            "multiline": False,
        },
        "timeout": 60,
        "done": "Spoken on the Mac.",
    },
    "lock": {
        "label": "Lock screen",
        "group": "Mac",
        "icon": "\U0001f512",
        "cmd": [
            "/usr/bin/osascript",
            "-e",
            'tell application "System Events" to keystroke "q" using {control down, command down}',
        ],
        "confirm": True,
        "timeout": 10,
        "done": "Locked the Mac (if Accessibility permission is granted).",
    },
    "display_sleep": {
        "label": "Display sleep",
        "group": "Mac",
        "icon": "\U0001f319",
        "cmd": ["/usr/bin/pmset", "displaysleepnow"],
        "confirm": True,
        "done": "Put the display to sleep.",
    },

    # --------------------------------------------------------------- Media --
    "volume_up": {
        "label": "Volume up",
        "group": "Media",
        "icon": "\U0001f50a",
        "cmd": [
            "/usr/bin/osascript",
            "-e", "set v to (output volume of (get volume settings)) + 10",
            "-e", "if v > 100 then set v to 100",
            "-e", "set volume output volume v",
        ],
        "done": "Turned the volume up.",
    },
    "volume_down": {
        "label": "Volume down",
        "group": "Media",
        "icon": "\U0001f509",
        "cmd": [
            "/usr/bin/osascript",
            "-e", "set v to (output volume of (get volume settings)) - 10",
            "-e", "if v < 0 then set v to 0",
            "-e", "set volume output volume v",
        ],
        "done": "Turned the volume down.",
    },
    "volume_mute": {
        "label": "Mute / unmute",
        "group": "Media",
        "icon": "\U0001f507",
        "cmd": [
            "/usr/bin/osascript",
            "-e", "set s to get volume settings",
            "-e", "set volume output muted (not (output muted of s))",
        ],
        "done": "Toggled mute.",
    },
    "spotify_playpause": {
        "label": "Spotify play / pause",
        "group": "Media",
        "icon": "\u23ef\ufe0f",
        "cmd": ["/usr/bin/osascript", "-e", 'tell application "Spotify" to playpause'],
        "done": "Toggled Spotify playback.",
    },
    "spotify_next": {
        "label": "Spotify next",
        "group": "Media",
        "icon": "\u23ed\ufe0f",
        "cmd": ["/usr/bin/osascript", "-e", 'tell application "Spotify" to next track'],
        "done": "Skipped to the next track.",
    },
}

# =============================================================================
# COPY-PASTE EXAMPLES - remove the leading "# " to enable one.
#
# Open an app:
# "notes": {
#     "label": "Notes", "group": "Apps", "icon": "\U0001f5d2\ufe0f",
#     "cmd": ["/usr/bin/open", "-a", "Notes"],
# },
#
# Open a URL:
# "calendar": {
#     "label": "Calendar", "group": "Web", "icon": "\U0001f4c5",
#     "cmd": ["/usr/bin/open", "https://calendar.google.com"],
# },
#
# Run a macOS Shortcut (create it in Shortcuts.app first, use its exact name):
# "shortcut_demo": {
#     "label": "My Shortcut", "group": "Mac", "icon": "\u26a1\ufe0f",
#     "cmd": ["/usr/bin/shortcuts", "run", "My Shortcut Name"],
#     "timeout": 60,
# },
#
# Run pre-written AppleScript:
# "dark_mode": {
#     "label": "Toggle dark mode", "group": "Mac", "icon": "\U0001f317",
#     "cmd": ["/usr/bin/osascript", "-e",
#             'tell application "System Events" to tell appearance preferences to set dark mode to not dark mode'],
# },
#
# Run a shell script (absolute path; the script is the trust boundary):
# "backup": {
#     "label": "Backup", "group": "Mac", "icon": "\U0001f4be",
#     "cmd": ["/bin/zsh", "/Users/you/bin/backup.sh"],
#     "confirm": True,
#     "timeout": 300,
# },
#
# Ask for text and pass it to a command as one argument:
# "say_custom": {
#     "label": "Say something", "group": "Mac", "icon": "\U0001f5e3\ufe0f",
#     "cmd": ["/usr/bin/say", "-f", "/dev/stdin"],
#     "input": {"label": "What should it say?", "target": "stdin", "multiline": False},
# },
# =============================================================================

# =============================================================================
# Helpers
# =============================================================================

def clip(text, limit):
    """Trim long command output so a broken action cannot flood the panel."""
    text = text or ""
    if len(text) <= limit:
        return text
    return text[:limit].rstrip() + "\n... (truncated)"


def is_private_ipv4(value):
    try:
        addr = ipaddress.ip_address(value)
    except ValueError:
        return False
    return (
        addr.version == 4
        and addr.is_private
        and not addr.is_loopback
        and not addr.is_link_local
    )


def detect_lan_ip():
    """Return (best_guess, all_candidates) for the Mac's private IPv4 LAN IP."""
    candidates = set()
    try:
        for info in socket.getaddrinfo(socket.gethostname(), None, socket.AF_INET):
            ip = info[4][0]
            if is_private_ipv4(ip):
                candidates.add(ip)
    except OSError:
        pass

    # Connecting a UDP socket sends no packets; it just asks the kernel which
    # local address would be used for the default route.
    default_ip = None
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        sock.connect(("192.0.2.1", 9))  # TEST-NET-1, never routed
        default_ip = sock.getsockname()[0]
    except OSError:
        pass
    finally:
        sock.close()

    if default_ip and is_private_ipv4(default_ip):
        return default_ip, sorted(candidates)
    if candidates:
        return sorted(candidates)[0], sorted(candidates)
    return None, sorted(candidates)


def generate_token():
    # 16 URL-safe characters, about 96 bits. The panel stores it after the
    # first QR scan, so it does not need to be short enough to type often.
    return secrets.token_urlsafe(12)


def write_token_file(token):
    STATE_DIR.mkdir(mode=0o700, parents=True, exist_ok=True)
    try:
        os.chmod(STATE_DIR, 0o700)
    except OSError:
        pass
    TOKEN_FILE.write_text(token + "\n", encoding="utf-8")
    try:
        os.chmod(TOKEN_FILE, 0o600)
    except OSError:
        pass


def load_token(force_new=False, override=None):
    if override:
        return override.strip()

    if force_new:
        token = generate_token()
        write_token_file(token)
        return token

    env_token = os.environ.get("PHONESIDE_TOKEN", "").strip()
    if env_token:
        return env_token

    STATE_DIR.mkdir(mode=0o700, parents=True, exist_ok=True)
    try:
        os.chmod(STATE_DIR, 0o700)
    except OSError:
        pass

    if TOKEN_FILE.exists():
        token = TOKEN_FILE.read_text(encoding="utf-8").strip()
        if token:
            try:
                os.chmod(TOKEN_FILE, 0o600)
            except OSError:
                pass
            return token

    token = generate_token()
    write_token_file(token)
    return token


def validate_actions(actions):
    """Fail fast with a readable error if the ACTIONS block is malformed."""
    if not isinstance(actions, dict) or not actions:
        raise ValueError("ACTIONS must be a non-empty dict.")

    groups = []
    for name, spec in actions.items():
        if not isinstance(name, str) or not name:
            raise ValueError("Every action needs a non-empty string name.")
        if not isinstance(spec, dict):
            raise ValueError('Action "%s" must be a dict.' % name)

        label = spec.get("label")
        group = spec.get("group")
        cmd = spec.get("cmd")

        if not isinstance(label, str) or not label.strip():
            raise ValueError('Action "%s" needs a non-empty "label".' % name)
        if not isinstance(group, str) or not group.strip():
            raise ValueError('Action "%s" needs a non-empty "group".' % name)
        if not isinstance(cmd, list) or not cmd:
            raise ValueError('Action "%s" needs a non-empty "cmd" list.' % name)
        if not all(isinstance(part, str) and part for part in cmd):
            raise ValueError('Action "%s" has a non-string or empty argv item.' % name)

        if group not in groups:
            groups.append(group)

        input_spec = spec.get("input")
        if input_spec is not None:
            if not isinstance(input_spec, dict):
                raise ValueError('Action "%s": "input" must be a dict.' % name)
            if input_spec.get("target") not in ("stdin", "arg"):
                raise ValueError(
                    'Action "%s": input.target must be "stdin" or "arg".' % name
                )

        timeout = spec.get("timeout", DEFAULT_TIMEOUT)
        if not isinstance(timeout, (int, float)) or timeout <= 0:
            raise ValueError('Action "%s": timeout must be a positive number.' % name)

    return groups


def format_cmd(cmd):
    timestamp = time.strftime("%Y%m%d-%H%M%S")
    home = str(Path.home())
    return [
        str(part).replace("{home}", home).replace("{ts}", timestamp)
        for part in cmd
    ]


def execute_action(spec, text):
    """Run one whitelisted argv list. Never uses a shell."""
    cmd = format_cmd(spec["cmd"])
    input_spec = spec.get("input")
    stdin_data = None

    if input_spec:
        if text is None or not text.strip():
            return {
                "ok": False,
                "message": "This action needs some text.",
                "output": None,
                "duration_ms": 0,
            }
        text = text[:MAX_TEXT_CHARS]
        if input_spec.get("target") == "stdin":
            stdin_data = text
        else:
            cmd.append(text)

    timeout = spec.get("timeout", DEFAULT_TIMEOUT)
    started = time.monotonic()
    run_kwargs = {
        "capture_output": True,
        "text": True,
        "errors": "replace",
        "timeout": timeout,
        "cwd": str(Path.home()),
    }
    if stdin_data is not None:
        run_kwargs["input"] = stdin_data
    else:
        run_kwargs["stdin"] = subprocess.DEVNULL

    try:
        proc = subprocess.run(cmd, **run_kwargs)
    except subprocess.TimeoutExpired:
        return {
            "ok": False,
            "message": "Timed out after %g seconds." % timeout,
            "output": None,
            "duration_ms": int((time.monotonic() - started) * 1000),
        }
    except FileNotFoundError:
        return {
            "ok": False,
            "message": "Command not found: %s" % cmd[0],
            "output": None,
            "duration_ms": int((time.monotonic() - started) * 1000),
        }
    except OSError as exc:
        return {
            "ok": False,
            "message": "Could not run the action: %s" % exc,
            "output": None,
            "duration_ms": int((time.monotonic() - started) * 1000),
        }

    elapsed = int((time.monotonic() - started) * 1000)

    if proc.returncode != 0:
        detail = (proc.stderr or proc.stdout or "").strip()
        if not detail:
            detail = "Command exited with status %d." % proc.returncode
        return {
            "ok": False,
            "message": clip(detail, 1500),
            "output": None,
            "duration_ms": elapsed,
        }

    output = None
    if spec.get("show_output"):
        output = clip((proc.stdout or "").strip() or "(empty)", 4000)

    return {
        "ok": True,
        "message": spec.get("done") or "Done.",
        "output": output,
        "duration_ms": elapsed,
    }


def print_qr(url):
    qr = shutil.which("qrencode")
    if not qr:
        print("  (Install qrencode for a scannable QR: brew install qrencode)")
        return
    try:
        subprocess.run(
            [qr, "-t", "ANSIUTF8", "-m", "1", "-l", "M", url],
            check=False,
        )
    except OSError:
        pass


def write_qr_png(url):
    qr = shutil.which("qrencode")
    if not qr:
        return None
    try:
        STATE_DIR.mkdir(mode=0o700, parents=True, exist_ok=True)
        subprocess.run(
            [qr, "-o", str(QR_PNG), "-s", "10", "-m", "2", "-l", "M", url],
            check=False,
            capture_output=True,
        )
        if QR_PNG.exists():
            os.chmod(QR_PNG, 0o600)
            return QR_PNG
    except OSError:
        pass
    return None


def firewall_is_on():
    try:
        out = subprocess.run(
            ["/usr/libexec/ApplicationFirewall/socketfilterfw", "--getglobalstate"],
            capture_output=True,
            text=True,
            timeout=3,
        ).stdout.lower()
        return "enabled" in out
    except (OSError, subprocess.SubprocessError):
        return False


def public_action(name, spec):
    input_spec = spec.get("input")
    public_input = None
    if input_spec:
        public_input = {
            "label": input_spec.get("label", "Text"),
            "placeholder": input_spec.get("placeholder", ""),
            "multiline": bool(input_spec.get("multiline", False)),
        }
    return {
        "name": name,
        "label": spec["label"],
        "group": spec["group"],
        "icon": spec.get("icon", "\u2022"),
        "confirm": bool(spec.get("confirm", False)),
        "input": public_input,
    }


class PhoneSideServer(ThreadingHTTPServer):
    daemon_threads = True
    allow_reuse_address = True

    def __init__(self, address, token, actions, groups, allowed_ips=None):
        self.token = token
        self.actions = actions
        self.groups = groups
        self.allowed_ips = set(allowed_ips or ())
        self._fail_lock = threading.Lock()
        self._failures = {}
        ThreadingHTTPServer.__init__(self, address, PhoneSideHandler)

    def client_allowed(self, ip):
        return not self.allowed_ips or ip in self.allowed_ips

    def blocked_for(self, ip):
        now = time.monotonic()
        with self._fail_lock:
            entry = self._failures.get(ip)
            if not entry:
                return 0
            until = entry.get("blocked_until", 0)
            if until > now:
                return int(until - now) + 1
            if until:
                self._failures.pop(ip, None)
            return 0

    def note_failure(self, ip):
        now = time.monotonic()
        with self._fail_lock:
            entry = self._failures.get(ip)
            if not entry or now - entry["first"] > FAIL_WINDOW:
                entry = {"count": 0, "first": now, "blocked_until": 0.0}
                self._failures[ip] = entry
            entry["count"] += 1
            if entry["count"] >= FAIL_LIMIT:
                entry["blocked_until"] = now + BLOCK_SECONDS
                entry["count"] = 0
                entry["first"] = now
            if len(self._failures) > 200:
                stale = [
                    key
                    for key, value in self._failures.items()
                    if now - value["first"] > 600
                    and value.get("blocked_until", 0) <= now
                ]
                for key in stale:
                    self._failures.pop(key, None)

    def clear_failures(self, ip):
        with self._fail_lock:
            self._failures.pop(ip, None)


class PhoneSideHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server_version = "PhoneSide"
    sys_version = ""

    def log_message(self, fmt, *args):
        # Suppress the default access log: it would include ?t=<token>.
        pass

    def _log(self, message):
        print("[%s] %s" % (time.strftime("%H:%M:%S"), message), flush=True)

    def _client_ip(self):
        return self.client_address[0]

    def _client_allowed(self):
        return self.server.client_allowed(self._client_ip())

    def _send_json(self, code, payload, extra_headers=None, close=False):
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Referrer-Policy", "no-referrer")
        if close:
            self.send_header("Connection", "close")
            self.close_connection = True
        for key, value in (extra_headers or {}).items():
            self.send_header(key, value)
        self.end_headers()
        try:
            self.wfile.write(body)
        except (BrokenPipeError, ConnectionResetError):
            pass

    def _serve_panel(self):
        try:
            body = PANEL_FILE.read_bytes()
        except OSError:
            self._send_json(
                500,
                {"ok": False, "message": "panel.html is missing next to server.py."},
            )
            return
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("X-Frame-Options", "DENY")
        self.send_header("Referrer-Policy", "no-referrer")
        self.send_header(
            "Content-Security-Policy",
            "default-src 'self'; script-src 'self' 'unsafe-inline'; "
            "style-src 'self' 'unsafe-inline'; img-src 'self' data:; "
            "connect-src 'self'; base-uri 'none'; form-action 'none'; "
            "frame-ancestors 'none'",
        )
        self.end_headers()
        try:
            self.wfile.write(body)
        except (BrokenPipeError, ConnectionResetError):
            pass

    def _origin_ok(self):
        origin = self.headers.get("Origin")
        if not origin:
            return True
        host = (self.headers.get("Host") or "").lower()
        return origin.lower() == ("http://" + host)

    def _require_auth(self):
        ip = self._client_ip()
        wait = self.server.blocked_for(ip)
        if wait > 0:
            self._log("%s is rate-limited (%ss left)" % (ip, wait))
            self._send_json(
                429,
                {
                    "ok": False,
                    "message": "Too many wrong tokens. Try again in %d seconds." % wait,
                },
                {"Retry-After": str(wait)},
            )
            return False

        header = self.headers.get("Authorization", "")
        supplied = header[7:].strip() if header[:7].lower() == "bearer " else ""
        try:
            ok = bool(supplied) and hmac.compare_digest(
                supplied.encode("utf-8"), self.server.token.encode("utf-8")
            )
        except (UnicodeError, TypeError):
            ok = False

        if ok:
            self.server.clear_failures(ip)
            return True

        self.server.note_failure(ip)
        self._log("%s auth failed" % ip)
        self._send_json(
            401,
            {"ok": False, "message": "Invalid or missing token."},
            {"WWW-Authenticate": 'Bearer realm="PhoneSide"'},
        )
        return False

    def do_GET(self):
        if not self._client_allowed():
            self._log("%s blocked by client allowlist" % self._client_ip())
            self._send_json(
                403,
                {"ok": False, "message": "This device is not allowed."},
                close=True,
            )
            return

        if not self._origin_ok():
            self._send_json(403, {"ok": False, "message": "Cross-origin request refused."})
            return

        path = urlparse(self.path).path

        if path in ("/", "/index.html", "/panel.html"):
            self._serve_panel()
            return

        if path == "/favicon.ico":
            self.send_response(204)
            self.send_header("Content-Length", "0")
            self.end_headers()
            return

        if path == "/health":
            self._send_json(200, {"ok": True, "app": "PhoneSide"})
            return

        if path == "/actions":
            if not self._require_auth():
                return
            self._send_json(
                200,
                {
                    "ok": True,
                    "groups": self.server.groups,
                    "actions": [
                        public_action(name, spec)
                        for name, spec in self.server.actions.items()
                    ],
                },
            )
            return

        self._send_json(404, {"ok": False, "message": "Not found."})

    def do_POST(self):
        if not self._client_allowed():
            self._log("%s blocked by client allowlist" % self._client_ip())
            self._send_json(
                403,
                {"ok": False, "message": "This device is not allowed."},
                close=True,
            )
            return

        path = urlparse(self.path).path
        if not path.startswith("/action/"):
            self._send_json(
                404, {"ok": False, "message": "Not found."}, close=True
            )
            return

        if not self._origin_ok():
            self._send_json(
                403,
                {"ok": False, "message": "Cross-origin request refused."},
                close=True,
            )
            return

        if self.headers.get("Transfer-Encoding"):
            self._send_json(
                411,
                {"ok": False, "message": "Chunked bodies are not supported."},
                close=True,
            )
            return

        try:
            length = int(self.headers.get("Content-Length", "0") or "0")
        except ValueError:
            self._send_json(
                400, {"ok": False, "message": "Bad Content-Length."}, close=True
            )
            return

        if length < 0 or length > MAX_BODY_BYTES:
            self._send_json(
                413, {"ok": False, "message": "Request body too large."}, close=True
            )
            return

        raw = self.rfile.read(length) if length else b""

        if not self._require_auth():
            return

        name = unquote(path[len("/action/"):])
        spec = self.server.actions.get(name)
        if not spec:
            self._send_json(404, {"ok": False, "message": "Unknown action."})
            return

        text = None
        if raw:
            try:
                payload = json.loads(raw.decode("utf-8"))
            except (UnicodeDecodeError, ValueError):
                self._send_json(
                    400, {"ok": False, "message": "Body must be JSON."}
                )
                return
            if not isinstance(payload, dict):
                self._send_json(
                    400, {"ok": False, "message": "Body must be a JSON object."}
                )
                return
            text = payload.get("text")
            if text is not None and not isinstance(text, str):
                self._send_json(
                    400, {"ok": False, "message": '"text" must be a string.'}
                )
                return

        result = execute_action(spec, text)
        self._log(
            "%s POST %s -> %s (%d ms)"
            % (
                self._client_ip(),
                name,
                "ok" if result["ok"] else "fail",
                result["duration_ms"],
            )
        )
        response = {
            "ok": result["ok"],
            "action": name,
            "message": result["message"],
        }
        if result.get("output") is not None:
            response["output"] = result["output"]
        self._send_json(200, response)

    def do_OPTIONS(self):
        # Same-origin fetch does not need CORS. Refusing preflight means a
        # random website cannot POST actions to this server.
        if not self._client_allowed():
            self._log("%s blocked by client allowlist" % self._client_ip())
            self._send_json(
                403,
                {"ok": False, "message": "This device is not allowed."},
                close=True,
            )
            return

        self._send_json(
            405,
            {"ok": False, "message": "CORS preflight is not supported."},
            {"Allow": "GET, POST"},
            close=True,
        )


def main():
    parser = argparse.ArgumentParser(
        description="Whitelist-only control panel for your Mac, served to a phone browser.",
        epilog=(
            "Examples:\n"
            "  python3 server.py\n"
            "  python3 server.py --new-token\n"
            "  python3 server.py --print-token\n"
            "  python3 server.py --allow-ip 192.168.0.123\n"
            "  python3 server.py --host 127.0.0.1 --port 8788"
        ),
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument(
        "--host",
        help="IPv4 address to bind (default: auto-detect the Mac's LAN IP)",
    )
    parser.add_argument(
        "--allow-ip",
        action="append",
        metavar="IP",
        help=(
            "only allow requests from this IPv4 address; repeatable. "
            "Loopback and the Mac's own bind address are added automatically."
        ),
    )
    parser.add_argument(
        "--port",
        type=int,
        default=DEFAULT_PORT,
        help="port to listen on (default: %d)" % DEFAULT_PORT,
    )
    parser.add_argument(
        "--token",
        help="override the stored token (visible in shell history; use for testing only)",
    )
    parser.add_argument(
        "--new-token",
        action="store_true",
        help="rotate the saved token before starting",
    )
    parser.add_argument(
        "--print-token",
        action="store_true",
        help="print the token and exit",
    )
    args = parser.parse_args()

    if args.token and args.new_token:
        parser.error("--token and --new-token cannot be used together.")
    if not (1 <= args.port <= 65535):
        parser.error("--port must be between 1 and 65535.")

    allowed_ips = set()
    for raw in args.allow_ip or []:
        for part in raw.split(","):
            part = part.strip()
            if not part:
                continue
            try:
                address = ipaddress.ip_address(part)
            except ValueError:
                parser.error("--allow-ip is not a valid IP address: %s" % part)
            if address.version != 4:
                parser.error("--allow-ip must be an IPv4 address: %s" % part)
            allowed_ips.add(str(address))

    try:
        groups = validate_actions(ACTIONS)
    except ValueError as exc:
        print("Config error in ACTIONS: %s" % exc, file=sys.stderr)
        return 2

    token = load_token(force_new=args.new_token, override=args.token)
    if args.print_token:
        print(token)
        return 0

    if not PANEL_FILE.exists():
        print("ERROR: panel.html is missing next to server.py.", file=sys.stderr)
        return 2

    candidates = []
    if args.host:
        host = args.host.strip()
        _, candidates = detect_lan_ip()
    else:
        host, candidates = detect_lan_ip()
        if not host:
            print(
                "Could not detect a private LAN IPv4 address.\n"
                "Find it with: ipconfig getifaddr en0\n"
                "Then run: python3 server.py --host <that-ip>",
                file=sys.stderr,
            )
            return 2

    advertise = host
    if host in ("0.0.0.0", "::"):
        advertise = detect_lan_ip()[0] or "127.0.0.1"
    elif host in ("127.0.0.1", "localhost"):
        advertise = "127.0.0.1"

    if allowed_ips:
        # Keep local testing possible; the phone IP is the only remote one.
        allowed_ips.add("127.0.0.1")
        try:
            if ipaddress.ip_address(advertise).version == 4:
                allowed_ips.add(advertise)
        except ValueError:
            pass

    url = "http://%s:%d/?t=%s" % (advertise, args.port, token)

    try:
        server = PhoneSideServer(
            (host, args.port), token, ACTIONS, groups, allowed_ips=allowed_ips
        )
    except OSError as exc:
        if exc.errno == errno.EADDRINUSE:
            print(
                "Port %d is already in use. Stop the other server or use --port."
                % args.port,
                file=sys.stderr,
            )
        else:
            print(
                "Could not listen on %s:%d: %s" % (host, args.port, exc),
                file=sys.stderr,
            )
        return 1

    print()
    print("  PhoneSide is running")
    print("  --------------------")
    print("  URL:     %s" % url)
    print("  Token:   %s" % token)
    print("  Bind:    %s:%d" % (host, args.port))
    print("  Actions: %d in %d groups" % (len(ACTIONS), len(groups)))
    if allowed_ips:
        print("  Allowed: %s" % ", ".join(sorted(allowed_ips)))

    if host == "0.0.0.0":
        print("  WARNING: listening on every interface. Trusted LAN only.")
    if advertise == "127.0.0.1":
        print("  NOTE: this URL works only on the Mac. For the phone, bind to the LAN IP.")
    others = [ip for ip in candidates if ip != advertise]
    if others:
        print("  Other LAN IPs: %s" % ", ".join(others))
    if firewall_is_on():
        print(
            "  Firewall is ON: allow incoming connections for python3/Terminal\n"
            "  if the phone cannot connect."
        )

    print()
    print("  Scan this with the phone camera (or open the URL above):")
    print()
    print_qr(url)
    png = write_qr_png(url)
    if png:
        print("  QR image (if the terminal one will not scan): %s" % png)
        print("  Open it with: open %s" % png)
    print()
    print("  Phone and Mac must be on the same trusted Wi-Fi/LAN.")
    print("  Press Ctrl+C to stop.")
    print()

    try:
        server.serve_forever(poll_interval=0.5)
    except KeyboardInterrupt:
        print("\n  Stopped.")
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
