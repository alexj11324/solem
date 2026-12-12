#!/bin/bash
set -eu
cd "$(dirname "$0")"
root=${1:-$(cd ../../.. && pwd)}
clang++ -Wall -std=c++17 -O3 -fobjc-arc -framework CoreGraphics -framework CoreText -framework CoreFoundation -framework Metal -framework MetalKit -framework Foundation -framework ImageIO -I"$root/marketing/film/desk" -I"$root/marketing/app-store/desk-v2" Chroma.mm -o "${2:-/tmp/solem-chroma}"
