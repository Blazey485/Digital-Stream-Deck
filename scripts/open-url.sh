#!/bin/zsh
# Open a URL (or bare host) in the default browser.
# Tries https first for bare hosts, then falls back to http.
set -u

raw="${1:-}"
if [ -z "$raw" ]; then
    exit 2
fi

case "$raw" in
    http://*|https://*) url="$raw" ;;
    *) url="https://$raw" ;;
esac

# For a bare host, probe https; if it is not reachable, use http.
case "$raw" in
    http://*|https://*) ;;
    *)
        if ! /usr/bin/curl -fsSIL --max-time 5 "$url" >/dev/null 2>&1; then
            url="http://$raw"
        fi
        ;;
esac

exec /usr/bin/open "$url"
