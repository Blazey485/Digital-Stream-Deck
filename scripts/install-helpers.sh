#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Run the Brewfile automatically from the starter scripts.
# Homebrew is optional: when it is missing, skip cleanly and keep starting.
set -u

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"

if ! command -v brew >/dev/null 2>&1; then
    echo "MacSide: Homebrew not found; skipping optional helpers (no QR code)."
    exit 0
fi

# Do not slow every launch with Homebrew's self-update.
export HOMEBREW_NO_AUTO_UPDATE=1

if brew bundle check --file "$APP_DIR/Brewfile" >/dev/null 2>&1; then
    echo "MacSide: optional helpers are already installed."
    exit 0
fi

echo "MacSide: installing optional helpers from Brewfile..."
if brew bundle install --file "$APP_DIR/Brewfile" 2>&1; then
    echo "MacSide: optional helpers are ready."
else
    echo "MacSide: optional helper install failed; continuing without them." >&2
fi
exit 0
