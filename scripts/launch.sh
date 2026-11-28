#!/bin/zsh
# Start PhoneSide, asking for macOS permissions first.
set -u

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$APP_DIR" || exit 1

# Pull the newest version before starting. update.sh never overwrites local
# edits and never blocks startup when GitHub is unreachable.
/bin/zsh "$APP_DIR/scripts/update.sh" 2>/dev/null || true

# Ask for permissions in the background so the panel starts immediately.
/bin/zsh "$APP_DIR/scripts/request-permissions.sh" &

exec /usr/bin/python3 "$APP_DIR/core/server.py" "$@"
