#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Double-click this from Finder to install MacSide's optional Homebrew helpers.
set -eu
DIR="$(cd "$(dirname "$0")" && pwd)"
exec "$DIR/Brewfile"
