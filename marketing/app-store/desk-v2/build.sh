#!/bin/bash
# From any directory, run bash /path/to/build.sh. The optional argument is the repo root.
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
root=$(cd "${1:-$src/../../..}" && pwd)
out="$src/exports"
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
cd "$stage"
mkdir tiles
clang++ -std=c++17 -O2 -fobjc-arc -framework Foundation -framework Metal -framework MetalKit -framework ImageIO -framework CoreGraphics "$src/Tiles.mm" -o shader-tiles
./shader-tiles "$root/Solem/Rendering/ThemeShaders.metal" "$root/Solem" tiles
# Only the background at the bottom of the archived screen is extended to fill the stand.
magick "$root/marketing/app-store/iPhone-6.9/01-idle.png" -crop 1092x2206+114+662 +repage -virtual-pixel mirror -set option:distort:viewport 1092x2366+0+0 -distort SRT 0 +repage PNG24:screen.png
clang++ -std=c++17 -O2 -fobjc-arc -framework Foundation -framework Metal -framework MetalKit "$src/DeskCover.mm" -o cover
./cover "$root/marketing/film/desk" screen.png | magick -size 1320x2868 -depth 8 rgba:- PNG24:cover.png
clang++ -std=c++17 -O2 -I"$root/marketing/film/desk" -framework CoreFoundation -framework ImageIO -framework CoreText -framework CoreGraphics "$src/Gallery.cpp" -o gallery
./gallery "$root"
for lang in en-US zh-Hans; do
  mkdir -p "$out/$lang"
  for file in "$lang"/*.png; do
    test "$(magick identify -format '%wx%h:%[opaque]:%[colorspace]' "$file")" = '1320x2868:True:sRGB' || { magick identify "$file"; exit 1; }
    cp "$file" "$out/$lang/"
  done
  magick montage "$lang"/*.png -tile 3x -geometry 490x1065+4+4 -background '#eae8e5' -quality 92 "$out/$lang.jpg"
done
