#!/bin/zsh
# Double-click this file to fetch the newest PhoneSide version from GitHub.
cd "$(dirname "$0")" || exit 1
/bin/zsh scripts/update.sh
echo "Press Return to close this window."
read -r answer || true
