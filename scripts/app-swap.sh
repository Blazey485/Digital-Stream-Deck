#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Replace a running MacSide.app with a staged update on next launch.
# The staged bundle is re-verified (signature, Team ID, notarization) here so
# a tampered marker or staging path can never be swapped into place.
set -eu

CURRENT="${1:-}"
NEW="${2:-}"
STATE="${3:-}"
TEAM_ID="${MACSIDE_TEAM_ID:-}"
HELPER="${0:h}/verify-release.sh"

[ -d "$CURRENT" ] || exit 0
[ -d "$NEW" ] || exit 0
[ -n "$STATE" ] || exit 0
[ -f "$HELPER" ] || { echo "app-swap: verification helper is missing." >&2; exit 1; }

# app-update.sh records the verified Team ID in state for the native app,
# which launches this helper without MACSIDE_TEAM_ID in its environment.
if [ -z "$TEAM_ID" ] && [ -s "$STATE/update/expected-team-id" ]; then
    TEAM_ID="$(/bin/cat "$STATE/update/expected-team-id")" || exit 1
fi
[ -n "$TEAM_ID" ] || { echo "app-swap: expected Team ID is missing; refusing to swap." >&2; exit 1; }
if [ -L "$NEW" ]; then echo "app-swap: staged bundle path is a symlink." >&2; exit 1; fi
/bin/zsh "$HELPER" verify-app "$NEW" "$TEAM_ID" || exit 1

/bin/mkdir -p "$STATE/backups" || exit 1
BACKUP="$STATE/backups/app-before-update-$(/bin/date +%Y%m%d%H%M%S)"
/bin/rm -rf "$BACKUP" || exit 1
/usr/bin/ditto "$CURRENT" "$BACKUP" >/dev/null 2>&1 || exit 1

STAGE="${CURRENT}.macside-new"
OLD="${CURRENT}.macside-old"
/bin/rm -rf "$STAGE" "$OLD" || exit 1
/usr/bin/ditto "$NEW" "$STAGE" >/dev/null 2>&1 || {
    /bin/rm -rf "$STAGE" || true
    exit 1
}
# Verify the copy that will actually be swapped in, not just its source.
/bin/zsh "$HELPER" verify-app "$STAGE" "$TEAM_ID" || {
    /bin/rm -rf "$STAGE" || true
    exit 1
}

/bin/mv "$CURRENT" "$OLD" || {
    /bin/rm -rf "$STAGE" || true
    exit 1
}
if ! /bin/mv "$STAGE" "$CURRENT"; then
    /bin/mv "$OLD" "$CURRENT" || true
    exit 1
fi

/bin/rm -f "$STATE/update/app-update.json" 2>/dev/null || true
/usr/bin/open -n "$CURRENT" >/dev/null 2>&1 || true
exit 0
