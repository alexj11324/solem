import React from "react";
import { AbsoluteFill, Audio, Sequence, staticFile } from "remotion";
import { Act1Opening } from "./scenes/Act1Opening";
import { Act2Themes } from "./scenes/Act2Themes";
import { Act3Pace } from "./scenes/Act3Pace";
import { Act4Soundscapes } from "./scenes/Act4Soundscapes";
import { Act5FlowAndLive } from "./scenes/Act5FlowAndLive";
import { Act6StatsAndSync } from "./scenes/Act6StatsAndSync";
import { Act7AwardsAndShare } from "./scenes/Act7AwardsAndShare";
import { Act8Finale } from "./scenes/Act8Finale";
import { ACTS } from "./themeData";

/**
 * Solem 1.0 Launch Film — 60 seconds (3600 frames @ 60 fps, 1920 x 1080).
 * 8 choreographed chapters covering every core feature of Solem 1.0:
 *   1. Opening & Native iOS 26 Liquid Glass (0:00 - 0:06)
 *   2. 14 Curated Living Metal Themes & Horizontal Swipe (0:06 - 0:16)
 *   3. Tactile Duration Ruler, ∞ Unlimited, Tags & Auto-Repeat (0:16 - 0:24)
 *   4. 15 Curated Soundscapes & Apple Music w/ real Clair de Lune & Rain (0:24 - 0:32)
 *   5. Distraction-Free Flow, Lock Screen Live Activities & Dynamic Island (0:32 - 0:41)
 *   6. Stats (Day/Week/Month/Year, Peak Hours), iCloud Sync & Apple Health (0:41 - 0:49)
 *   7. Achievements, 13 Sculpted 3D Awards & Full-Color Share Cards (0:49 - 0:55.5)
 *   8. Closing Signature + Solem App Icon + Available on the App Store (0:55.5 - 1:00)
 */
export const SolemPromo: React.FC = () => {
  return (
    <AbsoluteFill style={{ backgroundColor: "#050507" }}>
      <Audio src={staticFile("soundtrack.m4a")} />

      <Sequence
        name="Act 1 · Opening"
        from={ACTS.opening.start}
        durationInFrames={ACTS.opening.duration}
      >
        <Act1Opening />
      </Sequence>

      <Sequence
        name="Act 2 · 14 Metal Themes"
        from={ACTS.themes.start}
        durationInFrames={ACTS.themes.duration}
      >
        <Act2Themes />
      </Sequence>

      <Sequence
        name="Act 3 · Pace, Tags & Pomodoro"
        from={ACTS.pace.start}
        durationInFrames={ACTS.pace.duration}
      >
        <Act3Pace />
      </Sequence>

      <Sequence
        name="Act 4 · Soundscapes & Apple Music"
        from={ACTS.soundscapes.start}
        durationInFrames={ACTS.soundscapes.duration}
      >
        <Act4Soundscapes />
      </Sequence>

      <Sequence
        name="Act 5 · Deep Flow & Live Activities"
        from={ACTS.flowLive.start}
        durationInFrames={ACTS.flowLive.duration}
      >
        <Act5FlowAndLive />
      </Sequence>

      <Sequence
        name="Act 6 · Stats, Peak Hours & Sync"
        from={ACTS.statsSync.start}
        durationInFrames={ACTS.statsSync.duration}
      >
        <Act6StatsAndSync />
      </Sequence>

      <Sequence
        name="Act 7 · Achievements, 3D Awards & Share"
        from={ACTS.awardsShare.start}
        durationInFrames={ACTS.awardsShare.duration}
      >
        <Act7AwardsAndShare />
      </Sequence>

      <Sequence
        name="Act 8 · Finale & App Store"
        from={ACTS.finale.start}
        durationInFrames={ACTS.finale.duration}
      >
        <Act8Finale />
      </Sequence>
    </AbsoluteFill>
  );
};
