#!/bin/zsh
# Bring a git checkout up to date before PhoneSide starts.
# Safe by design: skips local edits, offline machines and non-git downloads.
set -u

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$APP_DIR" || exit 0

GIT_BIN=/usr/bin/git
if [ ! -x "$GIT_BIN" ] || ! "$GIT_BIN" --version >/dev/null 2>&1; then
    GIT_BIN="$(command -v git 2>/dev/null || true)"
fi
[ -n "$GIT_BIN" ] || exit 0

# A ZIP download has no git history, so there is nothing to fetch.
if ! "$GIT_BIN" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    exit 0
fi

# README tells people to edit server.py. Never overwrite those edits.
if [ -n "$("$GIT_BIN" status --porcelain 2>/dev/null)" ]; then
    echo "PhoneSide update skipped: local changes in this folder."
    exit 0
fi

BEFORE="$("$GIT_BIN" rev-parse HEAD 2>/dev/null || true)"
[ -n "$BEFORE" ] || exit 0

UPSTREAM="$("$GIT_BIN" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true)"
if [ -n "$UPSTREAM" ]; then
    GIT_TERMINAL_PROMPT=0 "$GIT_BIN" -c http.lowSpeedLimit=1000 \
        -c http.lowSpeedTime=5 pull --ff-only --quiet >/dev/null 2>&1 || {
        echo "PhoneSide update skipped: could not reach GitHub."
        exit 0
    }
else
    BRANCH="$("$GIT_BIN" symbolic-ref --short HEAD 2>/dev/null || true)"
    [ -n "$BRANCH" ] || exit 0
    GIT_TERMINAL_PROMPT=0 "$GIT_BIN" -c http.lowSpeedLimit=1000 \
        -c http.lowSpeedTime=5 pull --ff-only --quiet origin "$BRANCH" >/dev/null 2>&1 || {
        echo "PhoneSide update skipped: no upstream or could not reach GitHub."
        exit 0
    }
fi

AFTER="$("$GIT_BIN" rev-parse HEAD 2>/dev/null || true)"
if [ -n "$AFTER" ] && [ "$AFTER" != "$BEFORE" ]; then
    echo "PhoneSide updated: $("$GIT_BIN" log -1 --format='%h %s')"
fi
exit 0
