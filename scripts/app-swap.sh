#!/bin/zsh
# Replace a running MacSide.app with a staged update on next launch.
set -eu

CURRENT="${1:-}"
NEW="${2:-}"
STATE="${3:-}"

[ -d "$CURRENT" ] || exit 0
[ -d "$NEW" ] || exit 0
[ -n "$STATE" ] || exit 0

/bin/mkdir -p "$STATE/backups"
BACKUP="$STATE/backups/app-before-update-$(/bin/date +%Y%m%d%H%M%S)"
/bin/rm -rf "$BACKUP"
/usr/bin/ditto "$CURRENT" "$BACKUP" >/dev/null 2>&1 || exit 0

STAGE="${CURRENT}.macside-new"
OLD="${CURRENT}.macside-old"
/bin/rm -rf "$STAGE" "$OLD"
/usr/bin/ditto "$NEW" "$STAGE" >/dev/null 2>&1 || exit 0
/bin/mv "$CURRENT" "$OLD" || exit 0
if ! /bin/mv "$STAGE" "$CURRENT"; then
    /bin/mv "$OLD" "$CURRENT" || true
    exit 1
fi

/bin/rm -f "$STATE/update/app-update.json" 2>/dev/null || true
/usr/bin/open -n "$CURRENT" >/dev/null 2>&1 || true
exit 0
