#!/bin/bash
# Rebuilds Resources/AppIcon.icns from a 1024 px PNG already shaped for macOS
# (rounded body on a transparent canvas).
#
#   scripts/icon.sh path/to/icon-macos-1024.png
set -euo pipefail

SRC="$(realpath "${1:?path to icon-macos-1024.png}")"
cd "$(dirname "$0")/.."

SET="$(mktemp -d)/AppIcon.iconset"
mkdir -p "$SET"
for size in 16 32 128 256 512; do
    sips -z $size $size "$SRC" --out "$SET/icon_${size}x${size}.png" >/dev/null
    sips -z $((size * 2)) $((size * 2)) "$SRC" --out "$SET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o Resources/AppIcon.icns
echo "Built: Resources/AppIcon.icns"
