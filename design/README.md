# Solem — design handoff

Product: Solem, a native iOS Pomodoro / focus timer. Earlier concept images may refer to the working name Rill; use Solem going forward.

## Asset transfer status

The design archive has been assembled from the original conversation images. **Binary files are pending upload**: the current GitHub connector can write text and issues but cannot access the local image bytes directly. The paths below are the intended repository paths; do not assume the files exist until the archive has been extracted and committed. Do not replace the approved images with newly generated substitutes. The owner has the `solem-design-handoff.zip` archive.

## Authoritative visuals

| Intended path | Status / role |
| --- | --- |
| `design/prototypes/timer-four-themes-approved.webp` | User-supplied, approved four-theme layout; primary timer reference |
| `design/prototypes/timer-four-themes-original.png` | Original generated concept sheet |
| `design/prototypes/timer-fluted-glass.png` | Cropped view from approved sheet |
| `design/prototypes/timer-water.png` | Cropped view |
| `design/prototypes/timer-dithering.png` | Cropped view |
| `design/prototypes/timer-liquid-metal.png` | Cropped view |
| `design/prototypes/settings-branded-approved.png` | Accepted branded settings and focus-duration design; remove redundant adjustment controls |
| `design/icon/selected-icon-user-reference.webp` | User-selected icon screenshot; authoritative brand direction |
| `design/icon/original-four-icon-concepts.png` | Original concept sheet: top-left ONLY is selected |
| `design/icon/selected-icon-original-crop.png` | Extracted top-left tile, original resolution |
| `design/icon/standalone-render.png` | Separate generated render for comparison, not authority over selected tile |
| `assets/AppIcon.appiconset/AppIcon.png` | 1024×1024 opaque RGB full-bleed export from original selected crop; upscaled, corner pixels extended for system mask |
| `assets/AppIcon.appiconset/Contents.json` | Xcode asset catalog metadata; integrate into actual target once project exists |
| `design/references/paper-shaders-user-reference.webp` | User screenshot of Paper Shaders |
| `design/references/settings-rejected-original.png` | Rejected: overly busy settings with shader background and compressed controls |
| `design/references/settings-rejected-system-clone.png` | Rejected: generic iOS Settings clone |

## External references

- [Paper Shaders](https://shaders.paper.design/): fluted glass, water, image dithering and other visual techniques; verify upstream licenses before reusing code or images.
- [Apple HIG](https://developer.apple.com/design/human-interface-guidelines/)
- [Apple app icons](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- Mobbin design discovery: [Atoms](https://mobbin.com/screens/b8e1c25e-5c11-4475-9945-4c93794bd061), [Headspace](https://mobbin.com/screens/d1e9df65-1ac9-4f39-9063-ed9ea7f13aac), [stoic.](https://mobbin.com/screens/a6728a19-ed46-4262-8cd1-1ddf13a82f1b), [Open](https://mobbin.com/screens/fee05afb-a11e-4153-8da0-bdec3f742a74). These are research links, not licensed assets or pixel-perfect reference claims; screenshot inspection was not completed.

## Implementation contract

- Native SwiftUI interface; use Metal shaders for visual treatments, not for layout or timer logic. Separate rendering from state. Use real runtime rendering, not full-screen mockup screenshots as UI.
- Follow the approved timer layout, including Focus / Short Break / Long Break selector, large countdown, cycle indicator and central play/pause control.
- Default 25/5/15 minutes and four focus sessions before long break. User can change all four values in the dedicated Settings page; never force four cycles.
- All three modes require actual timer screens (25:00 / 05:00 / 15:00 with corresponding selection and configurable durations). The reference sheet only shows Focus; rest states must be designed using the same layout. Persist timer state independently from frames.
- Settings retains a branded warm ivory/amber design, editorial hierarchy and theme preview, not a generic Apple Settings clone. Respect Dynamic Type, accessibility, safe areas, contrast, Reduce Motion, and standard touch targets. Use a single coherent duration input (no redundant wheel and +/- control). Avoid invented product features.
- Icon: amber circle with cream fluted S-curves. No letters, words, tomato, clock, additional motif or sculptural 3D object. Use selected original art, not an alternative concept. Apple applies the outer mask; do not bake in rounded corners or external shadows. Verify small-size visibility and actual Home Screen/App Store display.
- Shader effects should remain subtle during focus; provide reduced/static motion and suspend rendering when offscreen/backgrounded. Benchmark energy, frame rate and thermal behavior on a real device. Do not embed unrelated or unlicensed reference photos.
- Acceptance: build the actual iOS target, capture real screenshots of all three modes, four themes and settings, compare against the approved references, and verify timer correctness, persistence and accessibility.
