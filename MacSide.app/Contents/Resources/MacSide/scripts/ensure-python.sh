#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Sourced by the starter scripts. Make sure a usable Python 3 is available.
# Uses only the shell so it can run before Python exists.

macside_find_python() {
    local candidate path
    for candidate in python3 /usr/bin/python3 /opt/homebrew/bin/python3 /usr/local/bin/python3; do
        path="$(command -v "$candidate" 2>/dev/null || true)"
        [ -n "$path" ] || continue
        if "$path" -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 9) else 1)' >/dev/null 2>&1; then
            printf '%s\n' "$path"
            return 0
        fi
    done
    return 1
}

if MACSIDE_PYTHON="$(macside_find_python)"; then
    export MACSIDE_PYTHON
    return 0 2>/dev/null || exit 0
fi

echo "MacSide: Python 3.9+ was not found."

if command -v brew >/dev/null 2>&1; then
    echo "MacSide: installing Python with Homebrew..."
    if brew install python && MACSIDE_PYTHON="$(macside_find_python)"; then
        export MACSIDE_PYTHON
        return 0 2>/dev/null || exit 0
    fi
    echo "MacSide: Homebrew could not install a usable Python 3." >&2
fi

cat >&2 <<'EOF'
MacSide needs Python 3.9+ to run its server.
Install it one of these ways, then start MacSide again:
  brew install python
  or download macOS Python from https://www.python.org/downloads/macos/
EOF
/usr/bin/open 'https://www.python.org/downloads/macos/' >/dev/null 2>&1 || true
return 1 2>/dev/null || exit 1
