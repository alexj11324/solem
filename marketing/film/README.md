# Solem · Launch Film (Remotion)

60-second flagship product film for **Solem 1.0** (`1920 × 1080 · 60 fps · stereo AAC 320 kbps`), built as an editable React + TypeScript Remotion composition powered by live GPU-rendered Metal shaders from `Solem/Rendering/ThemeShaders.metal`.

## Chapters (60s · 3,600 frames)

1. **Opening (0:00 – 0:06)** — Iconic colon orbs resolve into `25:00`, revealing iPhone 17 Pro running *Amber Sun* with iOS 26 Liquid Glass.
2. **14 Living Metal Themes (0:06 – 0:16)** — Live horizontal paging swipe across *Amber Sun*, *Tidal Dots*, *Architectural Glass*, *Nocturne Grain*, and *Curl Ink*, opening into the full 14-theme curated gallery wall.
3. **Pace, Tags & Pomodoro (0:16 – 0:24)** — Tactile duration ruler (`5–180 min` + `∞ Unlimited`), Focus Tags, and Auto-Repeat Pomodoro cycles.
4. **15 Soundscapes & Apple Music (0:24 – 0:32)** — Classical, Nature, and Apple Music tabs backed by real excerpts of bundled *Clair de Lune* and *Light Rain*.
5. **Deep Flow & Live Activities (0:32 – 0:41)** — Auto-hiding controls with 40 progress marks, transitioning to Lock Screen Live Activity, Dynamic Island, and Home Screen widgets.
6. **Stats, Sync & Apple Health (0:41 – 0:49)** — Day/Week/Month/Year focus charts, tag comparisons, Peak focus hours, Private iCloud Sync, and Apple Health Mindful Minutes.
7. **Achievements, 3D Awards & Share Cards (0:49 – 0:55.5)** — Full Achievements screen, 13 sculpted 3D medals (Sessions, Focus time, Streaks, Christmas 2026), and on-device full-color Share Cards.
8. **Finale (0:55.5 – 1:00)** — *Make time for focus.*, Solem App Icon, wordmark, and *Available on the App Store* badge.

## Commands

```bash
npm ci
npm run dev       # Preview and edit interactively in Remotion Studio
npm run render    # Export 1080p 60fps master to out/Solem-Promo-60s.mp4
npm run lint      # ESLint + TypeScript check
```

## Regenerating Metal Themes & Soundtrack

```bash
bash scripts/render_themes.sh       # Re-render all 14 pure-Metal themes from ThemeShaders.metal
python3 scripts/compose_score.py    # Re-synthesize the 60s stereo soundtrack + real audio excerpts
```
