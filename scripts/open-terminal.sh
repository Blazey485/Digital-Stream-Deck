#!/bin/zsh
# Open the best available terminal.
# Preference order: Rex, kitty, Ghostty, iTerm, then macOS Terminal.
set -u

# If the Rex CLI is on PATH, ask it for a fresh terminal session.
REX_BIN="$(command -v rex 2>/dev/null || true)"
if [ -n "$REX_BIN" ] && "$REX_BIN" new Terminal >/dev/null 2>&1; then
    echo "Opened a new Rex terminal."
    exit 0
fi

# Otherwise launch the first installed terminal app in preference order.
for app in Rex kitty Ghostty iTerm; do
    if /usr/bin/open -Ra "$app" >/dev/null 2>&1; then
        /usr/bin/open -a "$app"
        echo "Opened $app."
        exit 0
    fi
done

/usr/bin/open -a Terminal
echo "Opened Terminal (no Rex, kitty, Ghostty, or iTerm found)."
