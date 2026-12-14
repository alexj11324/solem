# Solem · Chapter One

[Watch the film](Solem-Chapter-One.mp4) · 32 seconds · 1920 × 1080

A blank chapter becomes a first line during one five-minute session. The film compresses elapsed time by cutting between screen recordings. The user interface, minute ruler, countdown values and first-session animation come from Solem running on a dedicated iPhone 17 Pro simulator at 1206 × 2622. The simulator status bar was set to 9:41 for continuity.

## Edit

Open HyperFrames Studio with `npm run dev` from this directory on macOS with Node 24, FFmpeg, Georgia and Helvetica Neue. The GSAP library loads from jsDelivr. Run `npm run check` to inspect the composition. To export another copy use

```sh
npm run render -- --fps 30 --quality high --output renders/Solem-Chapter-One.mp4
```

The timeline in index.html uses the recorded UI as video inside the silver iPhone bezel. The side views show Simplex Noise and Water in motion. The center view goes from the theme picker through the Water selection, opens the focus duration editor and shows the actual drag from 25 to 5 minutes. The typing and the cursor are editorial elements. The original stereo score switches from percussion to a quiet repeated figure and keyboard sounds for the writing scene.

## Sources

- The opening desk scene composites the app screen onto [Aathif Aarifeen’s iPhone 15 Pro Max photograph](https://www.pexels.com/photo/apple-iphone-15-pro-max-in-hand-of-person-sitting-at-desk-19747868/). The CSS projection follows the screen corners in the 7390 × 4929 original. The camera cutout and thumb retain the original photographic detail.
- The [keyboard footage](https://www.pexels.com/video/person-using-a-keyboard-2058803/) uses seconds 2–7 of the source. Both stock assets are from [Pexels](https://www.pexels.com/license/).
- The iPhone 17 Pro silver frame and display mask come from the [MacStories Apple Frames collection](https://github.com/viticci/frames-cli). The app mark comes from Solem's asset catalog.
