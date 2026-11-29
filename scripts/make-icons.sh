#!/bin/zsh
# Regenerates AppIcon.icns + PNGs from Resources/Brand/poise-icon.svg.
# Needs ImageMagick (brew install imagemagick). Only rerun when the artwork changes.
set -euo pipefail
cd "$(dirname "$0")/../Poise/Resources/Brand"
tmp=$(mktemp -d)
qlmanage -t -s 1024 -o "$tmp" poise-icon.svg >/dev/null
# qlmanage paints a white background; cut the squircle out as real transparency (1 px inset avoids a white fringe).
magick "$tmp/poise-icon.svg.png" \( -size 1024x1024 xc:black -fill white -draw "roundrectangle 101,101,922,922,184,184" \) \
  -alpha off -compose CopyOpacity -composite poise-icon-1024.png
set=$tmp/AppIcon.iconset; mkdir "$set"
for s in 16 32 128 256 512; do
  magick poise-icon-1024.png -resize ${s}x${s} "$set/icon_${s}x${s}.png"
  magick poise-icon-1024.png -resize $((s*2))x$((s*2)) "$set/icon_${s}x${s}@2x.png"
done
iconutil -c icns "$set" -o AppIcon.icns
rm -rf "$tmp"
echo "AppIcon.icns + poise-icon-1024.png written"
