import React from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";
import { EditorialCopy } from "../components/EditorialCopy";
import { IPhoneFrame } from "../components/IPhoneFrame";
import {
  appleSpring,
  easeInOutCubic,
  lerp,
  prog,
  sceneFade,
  SF_FONT,
} from "../motion";
import { ACTS } from "../themeData";

const HERO_MEDALS = [
  { file: "awards/TenAward.png", label: "10 Sessions", series: "Glass Bloom" },
  { file: "awards/HourFive.png", label: "5 Hours", series: "Brushed Metal" },
  { file: "awards/StreakSeven.png", label: "7-Day Streak", series: "Hexagon" },
  { file: "awards/Christmas2026.png", label: "Christmas 2026", series: "Limited" },
];

const SHARE_ORBS = [
  "orbs/AmberSunOrb.png",
  "orbs/HeatmapOrb.png",
  "orbs/WaterOrb.png",
  "orbs/FocusOrb.png",
  "orbs/MeshGradientOrb.png",
  "orbs/SpiralOrb.png",
  "orbs/AmberSunOrb.png",
  "orbs/DitheringOrb.png",
  "orbs/SimplexNoiseOrb.png",
  "orbs/AmberSunOrb.png",
];

/**
 * Act 7 (0:49 - 0:55.5 | 390 frames):
 * Phase A (0-210f | 49.0s-52.5s): Full Achievements page on iPhone (Up Next, Limited Edition,
 *                                 Sessions, Focus time, Daily streak) + 3D rotating sculpted medals!
 * Phase B (210-390f | 52.5s-55.5s): Warm alabaster Full-Color Share Card with theme orbs & medals.
 */
export const Act7AwardsAndShare: React.FC = () => {
  const frame = useCurrentFrame();
  const dur = ACTS.awardsShare.duration;

  // Transition from Phase A (Achievements & 3D Medals) to Phase B (Share Card) at f=210 (52.5s)
  const shareMix = easeInOutCubic(prog(frame, 198, 232));
  const phaseAOpacity = 1 - shareMix;

  const phoneIn = appleSpring(frame, 2, { damping: 24, stiffness: 135 });
  const cardIn = appleSpring(frame, 206, { damping: 22, stiffness: 130 });

  const sceneAlpha = sceneFade(frame, dur, 18, 22);

  return (
    <AbsoluteFill
      style={{
        backgroundColor: "#050507",
        opacity: sceneAlpha,
        overflow: "hidden",
      }}
    >
      {/* Seamless full-bleed warm gold/mint gallery ambient light */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "radial-gradient(ellipse 760px 520px at 52% 50%, rgba(255,176,74,0.14) 0%, rgba(96,196,168,0.05) 45%, transparent 75%)",
        }}
      />

      {/* PHASE A: Full Achievements Screen + 3D Rotating Sculpted Medals */}
      {phaseAOpacity > 0.01 && (
        <div
          style={{
            position: "absolute",
            inset: 0,
            display: "flex",
            alignItems: "center",
            justifyContent: "space-between",
            padding: "0 150px 0 140px",
            opacity: phaseAOpacity,
            transform: `scale(${lerp(1, 0.95, shareMix)})`,
          }}
        >
          {/* Left: Headline + Interactive 3D Sculpted Medal Gallery */}
          <div style={{ width: 780, fontFamily: SF_FONT }}>
            <EditorialCopy
              eyebrow="Badge System & Achievements"
              headline={"Collect 13\nsculpted awards."}
              body="Earn glass blooms, brushed-metal hour plaques, streak hexagons, and seasonal editions—all free, and turn every medal in 3D."
              frame={frame}
              startFrame={4}
            />

            {/* 4 Hero 3D Turning Sculpted Medals */}
            <div
              style={{
                marginTop: 42,
                display: "grid",
                gridTemplateColumns: "repeat(4, 1fr)",
                gap: 18,
                maxWidth: 720,
              }}
            >
              {HERO_MEDALS.map((m, idx) => {
                const enter = appleSpring(frame, 14 + idx * 9, {
                  damping: 20,
                  stiffness: 135,
                });
                const tiltY = Math.sin((frame / 60) * 1.55 + idx * 0.9) * 20;
                const tiltX = Math.cos((frame / 60) * 1.15 + idx * 0.7) * 7;

                return (
                  <div
                    key={m.label}
                    style={{
                      display: "flex",
                      flexDirection: "column",
                      alignItems: "center",
                      padding: "18px 10px 16px",
                      borderRadius: 24,
                      backgroundColor: "rgba(255,255,255,0.05)",
                      border: "1px solid rgba(255,255,255,0.11)",
                      opacity: enter,
                      transform: `translateY(${(1 - enter) * 28}px)`,
                      perspective: 700,
                    }}
                  >
                    <div
                      style={{
                        width: 112,
                        height: 112,
                        transform: `rotateY(${tiltY}deg) rotateX(${tiltX}deg)`,
                        filter: "drop-shadow(0 16px 26px rgba(0,0,0,0.55))",
                      }}
                    >
                      <Img
                        src={staticFile(m.file)}
                        style={{
                          width: "100%",
                          height: "100%",
                          objectFit: "contain",
                        }}
                      />
                    </div>
                    <div
                      style={{
                        marginTop: 12,
                        fontSize: 15,
                        fontWeight: 600,
                        color: "#f5f5f7",
                        letterSpacing: -0.2,
                      }}
                    >
                      {m.label}
                    </div>
                    <div
                      style={{
                        marginTop: 2,
                        fontSize: 12,
                        color: "rgba(255,255,255,0.48)",
                      }}
                    >
                      {m.series}
                    </div>
                  </div>
                );
              })}
            </div>
          </div>

          {/* Right: iPhone displaying authentic dark Achievements Page (03-milestones.png) */}
          <div
            style={{
              transform: `translateY(${(1 - phoneIn) * 44}px)`,
              opacity: phoneIn,
            }}
          >
            <IPhoneFrame height={870} statusBarScheme="dark">
              <div
                style={{
                  position: "absolute",
                  inset: 0,
                  backgroundColor: "#000000",
                  padding: "64px 18px 28px",
                  fontFamily: SF_FONT,
                  color: "#ffffff",
                  display: "flex",
                  flexDirection: "column",
                  gap: 14,
                  boxSizing: "border-box",
                }}
              >
                <div
                  style={{
                    fontSize: 28,
                    fontWeight: 700,
                    letterSpacing: -0.7,
                  }}
                >
                  Achievements
                </div>

                {/* Up Next Card */}
                <div
                  style={{
                    display: "flex",
                    alignItems: "center",
                    gap: 12,
                    padding: "13px 14px",
                    borderRadius: 20,
                    backgroundColor: "#1d1d1f",
                  }}
                >
                  <Img
                    src={staticFile("awards/StreakSevenOutline.png")}
                    style={{ width: 52, height: 52, objectFit: "contain", opacity: 0.72 }}
                  />
                  <div style={{ flex: 1 }}>
                    <div style={{ fontSize: 14.5, fontWeight: 600 }}>Up Next</div>
                    <div style={{ fontSize: 13, color: "#e4e4e7" }}>7-day streak</div>
                    <div style={{ fontSize: 12, color: "#8e8e93" }}>6 of 7 days</div>
                  </div>
                  <span style={{ fontSize: 13, fontWeight: 500, color: "#34d399" }}>
                    Show All
                  </span>
                </div>

                {/* Limited Edition Card */}
                <div
                  style={{
                    display: "flex",
                    alignItems: "center",
                    gap: 12,
                    padding: "13px 14px",
                    borderRadius: 20,
                    backgroundColor: "#1d1d1f",
                  }}
                >
                  <Img
                    src={staticFile("awards/Christmas2026Outline.png")}
                    style={{ width: 52, height: 52, objectFit: "contain", opacity: 0.72 }}
                  />
                  <div style={{ flex: 1 }}>
                    <div style={{ fontSize: 14.5, fontWeight: 600 }}>Limited Edition</div>
                    <div style={{ fontSize: 13, color: "#e4e4e7" }}>Christmas 2026</div>
                    <div style={{ fontSize: 12, color: "#8e8e93" }}>Dec 25, 2026</div>
                  </div>
                  <span style={{ fontSize: 13, fontWeight: 500, color: "#34d399" }}>
                    Preview
                  </span>
                </div>

                {/* Shelf 1: Sessions 2/4 */}
                <div style={{ marginTop: 4 }}>
                  <div
                    style={{
                      display: "flex",
                      justifyContent: "space-between",
                      alignItems: "baseline",
                      marginBottom: 10,
                    }}
                  >
                    <span style={{ fontSize: 17, fontWeight: 700, letterSpacing: -0.3 }}>
                      Sessions
                    </span>
                    <span style={{ fontSize: 13, color: "#8e8e93", fontVariantNumeric: "tabular-nums" }}>
                      2 / 4
                    </span>
                  </div>
                  <div style={{ display: "grid", gridTemplateColumns: "repeat(4, 1fr)", gap: 8 }}>
                    {[
                      { file: "awards/FirstAward.png", cap: "1", earned: true },
                      { file: "awards/TenAward.png", cap: "10", earned: true },
                      { file: "awards/FiftyAward.png", cap: "50", earned: false },
                      { file: "awards/HundredAward.png", cap: "100", earned: false },
                    ].map((b) => (
                      <div key={b.cap} style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 5 }}>
                        <Img
                          src={staticFile(b.file)}
                          style={{
                            width: 72,
                            height: 72,
                            objectFit: "contain",
                            filter: b.earned ? "none" : "grayscale(1) brightness(0.42)",
                          }}
                        />
                        <span style={{ fontSize: 12, color: b.earned ? "#f5f5f7" : "#71717a" }}>
                          {b.cap}
                        </span>
                      </div>
                    ))}
                  </div>
                </div>

                {/* Shelf 2: Focus time 2/4 */}
                <div style={{ marginTop: 2 }}>
                  <div
                    style={{
                      display: "flex",
                      justifyContent: "space-between",
                      alignItems: "baseline",
                      marginBottom: 10,
                    }}
                  >
                    <span style={{ fontSize: 17, fontWeight: 700, letterSpacing: -0.3 }}>
                      Focus time
                    </span>
                    <span style={{ fontSize: 13, color: "#8e8e93", fontVariantNumeric: "tabular-nums" }}>
                      2 / 4
                    </span>
                  </div>
                  <div style={{ display: "grid", gridTemplateColumns: "repeat(4, 1fr)", gap: 8 }}>
                    {[
                      { file: "awards/HourOne.png", cap: "1 hr", earned: true },
                      { file: "awards/HourFive.png", cap: "5 hr", earned: true },
                      { file: "awards/HourTwentyFiveOutline.png", cap: "25 hr", earned: false },
                      { file: "awards/HourHundredOutline.png", cap: "100 hr", earned: false },
                    ].map((b) => (
                      <div key={b.cap} style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 5 }}>
                        <Img
                          src={staticFile(b.file)}
                          style={{
                            width: 70,
                            height: 70,
                            objectFit: "contain",
                            opacity: b.earned ? 1 : 0.65,
                          }}
                        />
                        <span style={{ fontSize: 12, color: b.earned ? "#f5f5f7" : "#71717a" }}>
                          {b.cap}
                        </span>
                      </div>
                    ))}
                  </div>
                </div>

                {/* Shelf 3: Daily streak 1/4 */}
                <div style={{ marginTop: 2 }}>
                  <div
                    style={{
                      display: "flex",
                      justifyContent: "space-between",
                      alignItems: "baseline",
                      marginBottom: 8,
                    }}
                  >
                    <span style={{ fontSize: 17, fontWeight: 700, letterSpacing: -0.3 }}>
                      Daily streak
                    </span>
                    <span style={{ fontSize: 13, color: "#8e8e93", fontVariantNumeric: "tabular-nums" }}>
                      1 / 4
                    </span>
                  </div>
                  <div style={{ display: "grid", gridTemplateColumns: "repeat(4, 1fr)", gap: 8 }}>
                    {[
                      { file: "awards/StreakThree.png", cap: "3 days", earned: true },
                      { file: "awards/StreakSevenOutline.png", cap: "7 days", earned: false },
                      { file: "awards/StreakFourteen.png", cap: "14 days", earned: false },
                      { file: "awards/StreakThirty.png", cap: "30 days", earned: false },
                    ].map((b, i) => (
                      <div key={b.cap} style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 4 }}>
                        <Img
                          src={staticFile(b.file)}
                          style={{
                            width: 66,
                            height: 66,
                            objectFit: "contain",
                            filter:
                              b.earned || i === 1
                                ? "none"
                                : "grayscale(1) brightness(0.38)",
                            opacity: b.earned ? 1 : 0.65,
                          }}
                        />
                      </div>
                    ))}
                  </div>
                </div>
              </div>
            </IPhoneFrame>
          </div>
        </div>
      )}

      {/* PHASE B: Full-Color Milestone Share Card (52.5s - 55.5s) */}
      {shareMix > 0.01 && (
        <div
          style={{
            position: "absolute",
            inset: 0,
            display: "flex",
            alignItems: "center",
            justifyContent: "space-between",
            padding: "0 175px 0 150px",
            opacity: shareMix,
          }}
        >
          {/* Left Copy */}
          <div style={{ width: 720 }}>
            <EditorialCopy
              eyebrow="Shareable Focus Cards"
              headline={"Share your wins\nin full color."}
              body="Export crisp milestone cards rendered directly on your device—with your session orbs and earned medals."
              frame={frame}
              startFrame={204}
              pills={["Session Milestones", "Medal Cards", "100% On-Device"]}
            />
          </div>

          {/* Right: Editorial Warm Alabaster Share Card + Floating Medals */}
          <div
            style={{
              position: "relative",
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              perspective: 1100,
            }}
          >
            {/* Floating subtle surrounding medals */}
            <Img
              src={staticFile("awards/HundredAward.png")}
              style={{
                position: "absolute",
                top: -42,
                right: -68,
                width: 122,
                height: 122,
                objectFit: "contain",
                opacity: cardIn * 0.94,
                transform: `translateY(${Math.sin(frame / 28) * 6}px) rotate(8deg)`,
                filter: "drop-shadow(0 18px 28px rgba(0,0,0,0.55))",
                zIndex: 4,
              }}
            />
            <Img
              src={staticFile("awards/HourTwentyFive.png")}
              style={{
                position: "absolute",
                bottom: 24,
                left: -74,
                width: 116,
                height: 116,
                objectFit: "contain",
                opacity: cardIn * 0.94,
                transform: `translateY(${Math.cos(frame / 26) * 6}px) rotate(-7deg)`,
                filter: "drop-shadow(0 18px 28px rgba(0,0,0,0.55))",
                zIndex: 4,
              }}
            />

            {/* Pixel-faithful FocusCard (Solem/Views/FocusShareView.swift: 4:5 warm #f5f4ef) */}
            <div
              style={{
                width: 540,
                height: 675,
                borderRadius: 34,
                backgroundColor: "#f5f4ef",
                color: "#1a1917",
                padding: 46,
                boxSizing: "border-box",
                display: "flex",
                flexDirection: "column",
                justifyContent: "space-between",
                fontFamily: SF_FONT,
                boxShadow:
                  "0 44px 110px rgba(0,0,0,0.68), inset 0 0 0 1px rgba(255,255,255,0.65)",
                transform: `translateY(${(1 - cardIn) * 54}px) rotateY(${lerp(
                  10,
                  -4,
                  prog(frame, 206, 390),
                )}deg) scale(${0.92 + 0.08 * cardIn})`,
              }}
            >
              {/* Card Header */}
              <div
                style={{
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "space-between",
                }}
              >
                <div style={{ display: "flex", alignItems: "center", gap: 11 }}>
                  <Img
                    src={staticFile("brand/SolemMark.png")}
                    style={{ width: 38, height: 38, borderRadius: 9 }}
                  />
                  <span style={{ fontSize: 28, fontWeight: 600, letterSpacing: -0.6 }}>
                    Solem
                  </span>
                </div>
                <span style={{ fontSize: 19, fontWeight: 500, color: "#44403c" }}>
                  10 Dec 2026
                </span>
              </div>

              {/* Hero Time Readout */}
              <div style={{ marginTop: 40 }}>
                <div
                  style={{
                    display: "flex",
                    alignItems: "baseline",
                    gap: 10,
                    fontVariantNumeric: "tabular-nums",
                  }}
                >
                  <span style={{ fontSize: 112, fontWeight: 300, letterSpacing: -5, lineHeight: 0.95 }}>
                    4
                  </span>
                  <span style={{ fontSize: 48, fontWeight: 400, marginRight: 18 }}>hr</span>
                  <span style={{ fontSize: 112, fontWeight: 300, letterSpacing: -5, lineHeight: 0.95 }}>
                    12
                  </span>
                  <span style={{ fontSize: 48, fontWeight: 400 }}>min</span>
                </div>
                <div
                  style={{
                    marginTop: 12,
                    fontSize: 29,
                    fontWeight: 500,
                    letterSpacing: -0.4,
                    color: "#292524",
                  }}
                >
                  10 focus sessions
                </div>
              </div>

              {/* 2 x 5 Session Orb Collection */}
              <div
                style={{
                  display: "grid",
                  gridTemplateColumns: "repeat(5, 1fr)",
                  gap: 15,
                  paddingBottom: 6,
                }}
              >
                {SHARE_ORBS.map((orb, i) => {
                  const pop = appleSpring(frame, 218 + i * 4, {
                    damping: 18,
                    stiffness: 170,
                  });
                  return (
                    <div
                      key={i}
                      style={{
                        aspectRatio: "1 / 1",
                        borderRadius: "50%",
                        overflow: "hidden",
                        transform: `scale(${pop})`,
                        boxShadow: "0 6px 14px rgba(0,0,0,0.14)",
                      }}
                    >
                      <Img
                        src={staticFile(orb)}
                        style={{ width: "100%", height: "100%", objectFit: "cover" }}
                      />
                    </div>
                  );
                })}
              </div>
            </div>
          </div>
        </div>
      )}
    </AbsoluteFill>
  );
};
