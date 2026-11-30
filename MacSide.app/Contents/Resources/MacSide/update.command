#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Double-click this file to fetch the newest MacSide version from GitHub.
cd "$(dirname "$0")" || exit 1
/bin/zsh scripts/update.sh
echo "Press Return to close this window."
read -r answer || true
