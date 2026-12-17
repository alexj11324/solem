#!/usr/bin/env bash
set -euo pipefail

UDID="1E7EE6EA-929A-428D-B95F-85050970FC75"
APP="/tmp/solem-sim-dd/Build/Products/Debug-iphonesimulator/Solem.app"
BUNDLE_ID="com.alexjiang.Solem"
OUT_ROOT="/Users/alexjiang/Desktop/vibe/solem/marketing/cinetic/public/sim"

echo "==> Booting clean iPhone 18 Pro Max Simulator ($UDID)..."
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b
xcrun simctl ui "$UDID" appearance light || true
xcrun simctl status_bar "$UDID" override \
  --time "9:41" \
  --dataNetwork wifi \
  --wifiMode active \
  --wifiBars 3 \
  --cellularMode active \
  --cellularBars 4 \
  --batteryState charged \
  --batteryLevel 100 \
  --operatorName ""

echo "==> Installing Solem.app..."
xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
xcrun simctl uninstall "$UDID" "$BUNDLE_ID" 2>/dev/null || true
xcrun simctl install "$UDID" "$APP"

record_scene() {
  local locale="$1"
  local lang_arg="$2"
  local loc_arg="$3"
  local scene="$4"
  local secs="$5"

  local dir="${OUT_ROOT}/${locale}"
  mkdir -p "$dir"
  local raw="/tmp/solem-raw-${locale}-${scene}.mp4"
  local mp4="${dir}/${scene}.mp4"
  local png="${dir}/${scene}.png"

  rm -f "$raw" /tmp/solem-promo-ready
  xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
  sleep 0.3

  echo "==> [${locale}] Recording ${scene} (${secs}s)..."
  xcrun simctl launch "$UDID" "$BUNDLE_ID" \
    -AppleLanguages "$lang_arg" \
    -AppleLocale "$loc_arg" \
    -promoScene "$scene" >/dev/null

  # Wait up to 15s for app to signal first rendered frame
  local waited=0
  while [ ! -f /tmp/solem-promo-ready ] && [ $waited -lt 150 ]; do
    sleep 0.1
    waited=$((waited + 1))
  done
  sleep 0.15

  xcrun simctl io "$UDID" recordVideo --codec=h264 --force "$raw" >/dev/null 2>&1 &
  local rec_pid=$!
  sleep "$secs"
  kill -INT "$rec_pid" 2>/dev/null || true
  wait "$rec_pid" 2>/dev/null || true
  xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true

  # Transcode to crisp 586x1272 @ 30fps, keyframe every 15 frames for instant Remotion seeking
  ffmpeg -v error -y -i "$raw" \
    -vf "fps=30,scale=586:1272:flags=lanczos" \
    -c:v libx264 -crf 15 -preset fast -g 15 -pix_fmt yuv420p -movflags +faststart -an \
    "$mp4"

  # Extract crisp frame 0 poster PNG fallback
  ffmpeg -v error -y -i "$mp4" -frames:v 1 "$png"
  rm -f "$raw"
  echo "    saved $mp4 ($(du -h "$mp4" | awk '{print $1}'))"
}

for pair in "en:(en):en_US" "zh:(zh-Hans):zh_CN"; do
  IFS=':' read -r loc lang_arg loc_arg <<< "$pair"
  record_scene "$loc" "$lang_arg" "$loc_arg" "home-swipe"    9.6
  record_scene "$loc" "$lang_arg" "$loc_arg" "ruler-tags"    10.4
  record_scene "$loc" "$lang_arg" "$loc_arg" "soundscapes"   9.4
  record_scene "$loc" "$lang_arg" "$loc_arg" "deep-flow"     5.8
  record_scene "$loc" "$lang_arg" "$loc_arg" "stats"         7.2
  record_scene "$loc" "$lang_arg" "$loc_arg" "achievements"  8.6
  record_scene "$loc" "$lang_arg" "$loc_arg" "share"         3.6
done

echo "==> Generating verification contact sheets..."
for loc in en zh; do
  python3 - "$loc" <<'PY'
import sys, subprocess
from PIL import Image
loc = sys.argv[1]
scenes = ['home-swipe', 'ruler-tags', 'soundscapes', 'deep-flow', 'stats', 'achievements', 'share']
root = f'/Users/alexjiang/Desktop/vibe/solem/marketing/cinetic/public/sim/{loc}'
strips = []
for sc in scenes:
    tmp = f'/tmp/strip-{loc}-{sc}.jpg'
    subprocess.run([
        'ffmpeg', '-v', 'error', '-y', '-i', f'{root}/{sc}.mp4',
        '-vf', 'fps=6/9,scale=220:478,tile=6x1', '-frames:v', '1', tmp
    ], check=True)
    strips.append(Image.open(tmp))
w = max(im.width for im in strips)
h = sum(im.height for im in strips)
out = Image.new('RGB', (w, h), (255, 255, 255))
y = 0
for im in strips:
    out.paste(im, (0, y))
    y += im.height
out_path = f'/Users/alexjiang/Desktop/vibe/solem/marketing/cinetic/out/sim-verify-{loc}.jpg'
out.save(out_path, quality=88)
print('wrote', out_path)
PY
done

echo "==> Shutting down temporary capture simulator ($UDID)..."
xcrun simctl shutdown "$UDID" 2>/dev/null || true
echo "ALL_DONE"
