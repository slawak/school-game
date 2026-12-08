#!/bin/sh
# Dolphin can run this directly when the desktop entry is unsupported.
set -eu
cd -- "$(dirname -- "$0")"
exec python3 install.py --gui
