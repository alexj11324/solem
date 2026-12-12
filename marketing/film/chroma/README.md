# Solem • Chroma

[Watch the 24-second film](../public/Solem-Chroma.mp4). The two beads in a timer's colon return as a collection of completed sessions. The edit runs at 120 BPM, with the play press at 12 seconds, a completion chime at 16 and the signature at 22.

To rebuild the 1920 × 1080, 60 fps master on an Apple silicon Mac, use the Xcode command line tools, Metal, FFmpeg with libx264, and Python 3 with NumPy. Run from this directory with access to the GPU.

```sh
bash render.sh
```

To choose another destination, pass the checkout root, destination, width (multiple of 32), frame rate and shutter samples. For example, from this directory a quick preview takes the following command.

```sh
bash render.sh ../../.. /tmp/chroma-preview.mp4 1280 60 4
```

- Sequence.hpp controls choreography, camera projection and timing. The film compresses a 25-minute focus session into a few seconds.
- Chroma.mm and Chroma.metal draw the animated type, glass, fluted spheres and an illustrative reconstruction of the timer. The theme wheel and moving progress marks are motion graphics. The 32 backgrounds use Solem's Metal shaders and the same asset mapping as the App Store gallery. See [shader credits](../../../Solem/PaperShaders.txt).
- The milestone card is cropped from [the app capture](../public/share.png). Its 10 sessions and 4 h 12 min are sample data.
- score.py synthesizes the stereo music and synchronized cues at 48 kHz using NumPy.
