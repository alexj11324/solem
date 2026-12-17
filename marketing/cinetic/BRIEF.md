# Solem 1.0 — Launch Film Brief

- **Product:** Solem — a calm, native iOS focus timer for iPhone and iPad built with SwiftUI, real-time Metal shaders, and iOS 26 Liquid Glass.
- **Audience:** People who want uninterrupted deep work (writing, coding, studying, reading) without noisy productivity suites or accounts.
- **Promise:** Turn phone noise into a quieter space to focus—every session shaped by live light, sound, and tangible milestones.
- **Input -> Output:** A phone piling up with distractions -> one calm `25:00` session that becomes logged peak hours, 13 sculpted 3D awards, and a full-color 10-session share card.
- **Features worth a beat:**
  1. 14 curated pure-Metal living themes (swipe horizontally; Nocturne Grain & Curl Ink free forever)
  2. Tactile duration ruler (5–180 min + ∞ unlimited), Focus Tags (Work/Study/Reading + custom), Auto-Repeat Pomodoro
  3. 15 offline classical & nature soundscapes (Debussy *Clair de Lune*, *Light Rain*, etc.) + Apple Music playlists
  4. Distraction-free flow (controls fade away + 40 ticks) + Lock Screen Live Activities, Dynamic Island & widgets
  5. Focus Stats (Day/Week/Month/Year, tag breakdown, Peak focus hours) + Private iCloud Sync & Apple Health Mindful Minutes
  6. Achievements page + 13 sculpted 3D milestone awards (Sessions, Focus time, Streaks, Christmas 2026) + full-color Share Cards
- **Format:** 60-second flagship product launch film (`1920 × 1080`, `30 fps`, 1,800 frames), delivered in both **English (`main`)** and **Simplified Chinese (`zh`)**.
- **Brand & World:**
  - World: **Ink on white** — flat pure `#FFFFFF` ground from frame 0 to frame 1800, zero radial glow halos, zero ground-colour jumps.
  - Ink: `#0D0D0F` (statements & dark chrome), muted `#63636A`.
  - Accent: `#D96F12` (warm amber taken directly from Solem's *Amber Sun* icon; used only for meaning on <10% of frame).
  - Type: `Inter` (EN) / `PingFang SC` + `Inter` (ZH), sentence case, weight 450–560 (600–650 for spectacle & wordmark).
  - Assets: Real GPU-rendered Metal shader videos & stills from `Solem/Rendering/ThemeShaders.metal`, real Solem App Icon, Apple Health mark, 15 soundscape cover photos, 13 sculpted 3D award PNGs, real *Clair de Lune* & *Light Rain* audio clips, and a vector *Available on the App Store* badge at the closing lockup.
- **User directives translated to choices:**
  - Pure single ground ("要么纯黑，要么纯白") -> `#FFFFFF` flat ground across all 1,800 frames, never changing ground colour.
  - Zero glow halos ("不要光晕") -> zero `<Glow>`, zero radial gradients on the ground; depth strictly via crisp layered `softShadow` and scale/parallax.
  - Clear 60s pacing covering badges, Achievements, Stats -> dedicated readable beats for every surface at 30–44 px UI text, zero rushed montage.
  - Available on the App Store badge -> crisp vector black badge locked cleanly under the Solem icon and wordmark in the final 2.5s lockup.
  - Bilingual -> `main` (English) and `zh` (Simplified Chinese) compositions exported as `out/Solem-Promo-EN.mp4` and `out/Solem-Promo-ZH.mp4`.
