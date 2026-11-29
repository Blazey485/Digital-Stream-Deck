#!/bin/zsh
# Double-click this from Finder to install MacSide's optional Homebrew helpers.
set -eu
DIR="$(cd "$(dirname "$0")" && pwd)"
exec "$DIR/Brewfile"
