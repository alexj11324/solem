#!/bin/bash
set -euo pipefail
base="$PWD"
cd "$(dirname "$0")"
root=${1:-$(cd ../../.. && pwd)}
dest=${2:-"$PWD/../public/Solem-Chroma.mp4"}
[[ "$root" = /* ]] || root="$base/$root"
[[ "$dest" = /* ]] || dest="$base/$dest"
width=${3:-1920}
fps=${4:-60}
samples=${5:-8}
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
bash build.sh "$root" "$stage/render"
cp score.py "$stage/"
python3 "$stage/score.py"
"$stage/render" "$root" "$width" "$fps" 0 "$((24*fps))" "$samples" |
  ffmpeg -y -v error -f rawvideo -video_size "${width}x$((width*9/16))" -pixel_format rgba -framerate "$fps" -i - -i "$stage/score.wav" \
  -vf scale=out_color_matrix=bt709 -color_primaries bt709 -colorspace bt709 -color_trc bt709 \
  -c:v libx264 -threads 7 -preset veryfast -crf 14 -pix_fmt yuv420p -g "$fps" -c:a aac -b:a 320k -movflags +faststart "$stage/film.mp4"
mv "$stage/film.mp4" "$dest"
