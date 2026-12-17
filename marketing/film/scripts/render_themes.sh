#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
ROOT=$(cd ../../.. && pwd)
SHADERS="$ROOT/Solem/Rendering/ThemeShaders.metal"
OUT_DIR="$ROOT/marketing/film/public/themes"
mkdir -p "$OUT_DIR"

BIN=$(mktemp -t solem-theme-render)
trap 'rm -f "$BIN"' EXIT

clang++ -Wall -std=c++17 -O3 -fobjc-arc \
  -framework CoreGraphics -framework Foundation -framework ImageIO -framework Metal \
  render_themes.mm -o "$BIN"

# All 14 curated pure-Metal focus themes in Solem 1.0 (Shared/ContentCatalog.swift -> isFocusCurated)
THEMES=(
  tidalDots
  eclipseMist
  nocturneGrain
  architecturalGlass
  brushedTitanium
  dusk
  amberSun
  solarHorizon
  silkRibbon
  zenRipple
  breatheHalo
  warmPrism
  auroraSilk
  curlInk
)

echo "Rendering 14 curated theme stills (600x800)..."
for id in "${THEMES[@]}"; do
  "$BIN" png "$SHADERS" "${id}Fragment" 600 800 3.2 "$OUT_DIR/${id}.png"
done

# Hero phone-screen live 60fps portrait videos (540x1174 matches 1206x2622 iPhone 17 Pro aspect ratio, even dims)
HERO_THEMES=(
  amberSun
  tidalDots
  nocturneGrain
  curlInk
  eclipseMist
  dusk
  solarHorizon
  auroraSilk
)

echo "Rendering hero live 60fps portrait shader videos (540x1174, 8s)..."
for id in "${HERO_THEMES[@]}"; do
  echo "  -> $id"
  "$BIN" video "$SHADERS" "${id}Fragment" 540 1174 60 480 1.2 | \
    ffmpeg -y -v error -f rawvideo -video_size 540x1174 -pixel_format bgra -framerate 60 -i - \
      -vf scale=out_color_matrix=bt709 -color_primaries bt709 -colorspace bt709 -color_trc bt709 \
      -c:v libx264 -preset fast -crf 16 -pix_fmt yuv420p -g 15 -movflags +faststart \
      "$OUT_DIR/${id}-phone.mp4"
done

# Ambient landscape hero loop for opening/closing glow backdrop (960x540, 8s @ 60fps)
echo "Rendering ambient landscape backdrop loops..."
for id in nocturneGrain amberSun auroraSilk; do
  "$BIN" video "$SHADERS" "${id}Fragment" 960 540 60 480 2.0 | \
    ffmpeg -y -v error -f rawvideo -video_size 960x540 -pixel_format bgra -framerate 60 -i - \
      -vf scale=out_color_matrix=bt709 -color_primaries bt709 -colorspace bt709 -color_trc bt709 \
      -c:v libx264 -preset fast -crf 18 -pix_fmt yuv420p -g 15 -movflags +faststart \
      "$OUT_DIR/${id}-wide.mp4"
done

echo "Done! Rendered all 14 curated Metal theme assets to $OUT_DIR"
