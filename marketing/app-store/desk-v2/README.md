# Solem App Store gallery · iPhone 6.9″

Each directory in `exports` contains six portrait 1320 × 2868 opaque sRGB PNGs in listing order. The two JPEGs are review sheets. Simplified Chinese localizes the marketing copy. The captured app interface remains English.

## Rebuild

On macOS with Metal, Xcode and ImageMagick, run `bash marketing/app-store/desk-v2/build.sh` from the repo root. Edit the headline pairs in Gallery.cpp. The script writes the exports in place and uses a temporary directory for intermediate files.

The first screenshot places the existing iPhone screen crop on a silver stand rendered with the film’s C++ and Metal scene. The cropped source ends before the phone’s bottom edge, so the background below the controls continues by reflection. The second uses native shader samples rendered at 1.15 seconds and the original running screen. The third pairs the archived duration editor with the saved [unlimited control](unlimited.png). The fourth and fifth use the activity and chart crops in marketing/film/public. The last uses the original share UI and Solem’s widget orbs. The times in the two activity examples are independent. This is a composite marketing set using existing product imagery, not a new simulator capture.

## Reference selection

US App Store snapshot, 2026-12-12. Minimum 10,000 ratings and 4.5 stars. Ratings measure feedback volume. Downloads and conversion rates are unknown.

| Reference | US ratings | Design choice |
| --- | --- | --- |
| [Flip Clock](https://apps.apple.com/us/app/flip-clock-digital-desk-widget/id1181028777) | 72,163 · 4.6 | Lead with a legible working clock and a recognizable viewing context. |
| [Forest](https://apps.apple.com/us/app/forest-focus-for-productivity/id866450515) | 49,644 · 4.8 | Link repeated sessions to a visible collection. |
| [Focus Keeper](https://apps.apple.com/us/app/focus-keeper-pomodoro-timer/id867374917) | 31,817 · 4.8 | Show the timer first and pull out the weekly chart for legibility. |
| [FocusFlight](https://apps.apple.com/us/app/focusflight-focus-timer/id6648771147) | 10,151 · 4.8 | Change scale and angle across the opening pair, then show the activity in use. |

No competitor assets, awards, download statistics or unverified Pro unlock claims are included in the listing images.
