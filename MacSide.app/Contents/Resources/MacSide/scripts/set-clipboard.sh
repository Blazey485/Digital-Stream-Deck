#!/bin/zsh
# Copy phone-supplied stdin to the Mac clipboard. No shell interpretation.
set -eu
/usr/bin/pbcopy
echo "Copied to the Mac clipboard."
