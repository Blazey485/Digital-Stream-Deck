#!/usr/bin/env ruby
# Created by @Blazey485 — MacSide · https://github.com/Blazey485/MacSide
# SPDX-License-Identifier: MIT
# MacSide optional helpers - run this file to install them.
#
#   ./Brewfile                          install or update all helpers
#   brew bundle check --file Brewfile   check what is missing
#
# Clipboard, media keys, screenshots, volume, lock, Wi-Fi, dark mode, and
# custom apps use built-in macOS tools and need no Homebrew package.

if respond_to?(:brew)
  # Evaluated by `brew bundle`: declare the packages.
  brew "blueutil"          # Bluetooth toggle and Privacy mode
  brew "switchaudio-osx"   # Next audio output and Audio output buttons
  brew "qrencode"          # QR code in the Terminal and PNG file
else
  # Run directly: hand this same file to Homebrew to install everything in it.
  exec("brew", "bundle", "--file", __FILE__)
end
