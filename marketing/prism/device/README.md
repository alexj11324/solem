# Solem countdown product shot

The 4-second shot uses Three.js for a procedural silver iPhone 17 Pro model and the actual Solem Water focus timer recording for the screen. The studio rig uses HDR reflections on curved aluminum and a moving reflection on the front glass. All device geometry is authored in scene.js. The model uses the measured body and screen geometry with visually approximated edge and hardware details.

The input was recorded in the Solem app on an iPhone 17 Pro simulator. Source times run from 0.25 s through 4.25 s in focus.mov. The camera settles into the full front view at 2.23 s and reaches the countdown at the final frame.

To rebuild, place the original focus.mov in this directory and use Node.js, macOS Google Chrome and FFmpeg.

```sh
npm ci
mkdir -p plate
ffmpeg -hide_banner -loglevel error -ss 0.25 -i focus.mov -t 4 -vf fps=30 -start_number 0 -q:v 2 plate/%03d.jpg
node render.mjs
```

The `SOL_CHROME` environment variable can supply another Chromium executable. Run `node render.mjs --preview` for stills at five points in the shot.

Device reference. [Apple iPhone 17 Pro technical specifications](https://support.apple.com/en-us/125090) and [Apple dimensional drawings](https://developer.apple.com/download/files/accessories/dimensional-drawings/iphone-17-pro.pdf).
