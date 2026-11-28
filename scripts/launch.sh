#!/bin/zsh
# Start PhoneSide, asking for macOS permissions first.
set -u

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$APP_DIR" || exit 1

# Ask for permissions in the background so the panel starts immediately.
/bin/zsh "$APP_DIR/scripts/request-permissions.sh" &

exec /usr/bin/python3 server.py "$@"
