#!/bin/zsh
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# Copy phone-supplied stdin to the Mac clipboard. No shell interpretation.
set -eu
/usr/bin/pbcopy
echo "Copied to the Mac clipboard."
