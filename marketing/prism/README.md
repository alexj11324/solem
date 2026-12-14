# Solem · Prism

[Watch the film](Solem-Prism.mp4) · 24 seconds · 1920 × 1080 · 30 fps

The wordmark takes on the surfaces of Solem themes. All 32 previews open around the theme count. Simplex Noise fills the letters of Focus, then the image expands through the type. The timer ruler and the phone move on the beat. The mix pulls back while the timer runs. Progress marks close around the first badge and more awards move through the sentence.

## Edit and render

Run `npm run dev` in this folder for HyperFrames Studio. Use macOS, Node 24, FFmpeg and network access for GSAP on jsDelivr. The display type uses the macOS system font. Run `npm run check`, then export a copy with

```sh
npm run render -- --fps 30 --quality high --output renders/Solem-Prism.mp4
```

The main timeline is in index.html. To change the 3D shot, follow [the Three.js rebuild guide](device/README.md) and copy the resulting device/phone.mp4 to assets/phone.mp4.

## Materials

- The 32 stills and three moving backgrounds are rendered with Solem’s Metal theme code. The flower themes use the earlier Paper Flowers texture from the film checkout. The order is in assets/thumbs/order.txt.
- The editor, running Water theme and last second come from the existing iPhone 17 Pro simulator recordings of one five-minute session. Cuts remove pauses and compress elapsed time. The front bezel is from [MacStories Frames](https://github.com/viticci/frames-cli). The rotating handset is a custom Three.js model with approximated hardware details.
- The 40 progress marks collapsing into the first badge and the award sequence are motion graphics using Solem artwork. The montage shows different milestones across sessions.
- The stereo score is an original 120 BPM arrangement. [Introducing Apple Creator Studio](https://www.youtube.com/watch?v=ISYIEmQxs2M) informed the typography and pacing. All picture and sound in this cut are independent of the reference film.
