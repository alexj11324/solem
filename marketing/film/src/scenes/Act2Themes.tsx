import React from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";
import { EditorialCopy } from "../components/EditorialCopy";
import { IPhoneFrame } from "../components/IPhoneFrame";
import { TimerScreen } from "../components/TimerScreen";
import {
  appleSpring,
  easeInOutCubic,
  easeOutCubic,
  lerp,
  prog,
  sceneFade,
  SF_FONT,
} from "../motion";
import { ACTS, CURATED_THEMES, THEME_BY_ID } from "../themeData";

const SWIPE_SEQUENCE = [
  "amberSun",
  "tidalDots",
  "architecturalGlass",
  "nocturneGrain",
  "curlInk",
] as const;

/**
 * Act 2 (0:06 - 0:16 | 600 frames):
 * 0-360f (6s-12s): Live 1:1 horizontal swipe paging across 5 signature pure-Metal themes
 *                  with authentic floating theme toast & adaptive light/dark Liquid Glass.
 * 360-600f (12s-16s): Opens into the full 14-theme curated Metal gallery wall
 *                     highlighting Nocturne Grain & Curl Ink as Free Forever.
 */
export const Act2Themes: React.FC = () => {
  const frame = useCurrentFrame();
  const dur = ACTS.themes.duration;

  // Phase A (0-360f) vs Phase B (360-600f)
  const galleryMix = easeInOutCubic(prog(frame, 348, 396));
  const phaseAOpacity = 1 - easeOutCubic(prog(frame, 340, 376));

  // Four smooth horizontal swipes aligned to audio cues at 7.2s(72f), 8.4s(144f), 9.6s(216f), 10.8s(288f)
  const s1 = appleSpring(frame, 70, { damping: 24, stiffness: 145 });
  const s2 = appleSpring(frame, 142, { damping: 24, stiffness: 145 });
  const s3 = appleSpring(frame, 214, { damping: 24, stiffness: 145 });
  const s4 = appleSpring(frame, 286, { damping: 24, stiffness: 145 });
  const pageFloat = s1 + s2 + s3 + s4; // 0 -> 4
  const activeIdx = Math.min(4, Math.round(pageFloat));
  const activeTheme = THEME_BY_ID[SWIPE_SEQUENCE[activeIdx]];

  // Toast visibility after each swipe settles
  const swipeStarts = [70, 142, 214, 286];
  let toastOpacity = 0;
  let toastTitle = "";
  for (let i = 0; i < swipeStarts.length; i++) {
    const start = swipeStarts[i];
    const local = frame - start;
    if (local >= 4 && local < 64) {
      toastTitle = THEME_BY_ID[SWIPE_SEQUENCE[i + 1]].title;
      const fin = easeOutCubic(prog(local, 4, 16));
      const fout = 1 - easeOutCubic(prog(local, 48, 64));
      toastOpacity = Math.min(fin, fout);
    }
  }

  // Subtle horizontal gesture finger hint during swipe 1 & 2
  const gestureVis =
    Math.max(
      Math.sin(Math.PI * prog(frame, 64, 96)),
      Math.sin(Math.PI * prog(frame, 136, 168)),
    ) * 0.85;
  const gestureShift =
    frame < 120
      ? lerp(46, -46, easeInOutCubic(prog(frame, 64, 96)))
      : lerp(46, -46, easeInOutCubic(prog(frame, 136, 168)));

  const phoneHeight = 870;
  const bezel = Math.round(phoneHeight * 0.0155);
  const screenH = phoneHeight - bezel * 2;
  const screenW = Math.round(screenH * (1206 / 2622));

  const sceneAlpha = sceneFade(frame, dur, 18, 20);

  return (
    <AbsoluteFill
      style={{
        backgroundColor: "#060609",
        opacity: sceneAlpha,
        overflow: "hidden",
      }}
    >
      {/* Dynamic full-bleed ambient glow tinted by the active Metal theme */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background: `radial-gradient(circle 620px at 74% 52%, ${activeTheme.accent}30 0%, ${activeTheme.accent}0a 44%, transparent 72%)`,
          opacity: phaseAOpacity,
        }}
      />

      {/* PHASE A: Split-stage Live Horizontal Swipe Demo */}
      {phaseAOpacity > 0.005 && (
        <div
          style={{
            position: "absolute",
            inset: 0,
            display: "flex",
            alignItems: "center",
            justifyContent: "space-between",
            padding: "0 150px 0 140px",
            opacity: phaseAOpacity,
            transform: `scale(${lerp(1, 0.94, 1 - phaseAOpacity)})`,
          }}
        >
          {/* Left editorial copy + active theme pill readout */}
          <div style={{ width: 760 }}>
            <EditorialCopy
              eyebrow="14 Living Metal Themes"
              headline={"Swipe to shift\nthe mood."}
              body="Pure GPU shaders written in Metal—fluid at 60 fps. Swipe horizontally on your timer to find your atmosphere."
              frame={frame}
              startFrame={4}
            />

            {/* Live active theme indicator */}
            <div
              style={{
                marginTop: 42,
                display: "flex",
                alignItems: "center",
                gap: 18,
                fontFamily: SF_FONT,
              }}
            >
              <div
                style={{
                  display: "inline-flex",
                  alignItems: "center",
                  gap: 12,
                  padding: "12px 22px",
                  borderRadius: 999,
                  backgroundColor: "rgba(255,255,255,0.08)",
                  border: "1px solid rgba(255,255,255,0.16)",
                }}
              >
                <div
                  style={{
                    width: 12,
                    height: 12,
                    borderRadius: "50%",
                    backgroundColor: activeTheme.accent,
                    boxShadow: `0 0 12px ${activeTheme.accent}`,
                  }}
                />
                <span
                  style={{
                    fontSize: 22,
                    fontWeight: 500,
                    color: "#ffffff",
                    letterSpacing: -0.3,
                    minWidth: 196,
                  }}
                >
                  {activeTheme.title}
                </span>
                <span
                  style={{
                    fontSize: 13,
                    fontWeight: 600,
                    padding: "4px 10px",
                    borderRadius: 999,
                    backgroundColor: activeTheme.isFree
                      ? "#ffffff"
                      : "rgba(255,255,255,0.14)",
                    color: activeTheme.isFree ? "#09090b" : "rgba(255,255,255,0.82)",
                    letterSpacing: "0.03em",
                    textTransform: "uppercase",
                  }}
                >
                  {activeTheme.isFree ? "Free" : "Pro"}
                </span>
              </div>

              {/* 5 pager dots */}
              <div style={{ display: "flex", gap: 8 }}>
                {SWIPE_SEQUENCE.map((id, i) => (
                  <div
                    key={id}
                    style={{
                      width: i === activeIdx ? 24 : 8,
                      height: 8,
                      borderRadius: 99,
                      backgroundColor:
                        i === activeIdx ? "#ffffff" : "rgba(255,255,255,0.28)",
                    }}
                  />
                ))}
              </div>
            </div>
          </div>

          {/* Right iPhone with real horizontal paging strip */}
          <div style={{ position: "relative" }}>
            <IPhoneFrame
              height={phoneHeight}
              statusBarScheme={activeTheme.timerScheme}
            >
              <div
                style={{
                  display: "flex",
                  width: screenW * SWIPE_SEQUENCE.length,
                  height: screenH,
                  transform: `translateX(${-pageFloat * screenW}px)`,
                }}
              >
                {SWIPE_SEQUENCE.map((id, idx) => (
                  <div
                    key={id}
                    style={{
                      width: screenW,
                      height: screenH,
                      flexShrink: 0,
                    }}
                  >
                    <TimerScreen
                      themeId={id}
                      displayText="25:00"
                      soundLabel={idx === 1 ? "Light Rain" : "Clair de Lune"}
                      soundIcon={idx === 1 ? "rain" : "piano"}
                      themeToast={idx === activeIdx ? toastTitle : undefined}
                      themeToastOpacity={idx === activeIdx ? toastOpacity : 0}
                      videoStartFrom={idx * 24}
                    />
                  </div>
                ))}
              </div>

              {/* Tactile translucent swipe indicator */}
              {gestureVis > 0.02 && (
                <div
                  style={{
                    position: "absolute",
                    bottom: 136,
                    left: "50%",
                    transform: `translateX(calc(-50% + ${gestureShift}px))`,
                    width: 44,
                    height: 44,
                    borderRadius: "50%",
                    background:
                      "radial-gradient(circle, rgba(255,255,255,0.68) 0%, rgba(255,255,255,0.16) 70%, transparent 100%)",
                    border: "1.5px solid rgba(255,255,255,0.75)",
                    boxShadow: "0 6px 20px rgba(0,0,0,0.32)",
                    opacity: gestureVis,
                    zIndex: 35,
                  }}
                />
              )}
            </IPhoneFrame>
          </div>
        </div>
      )}

      {/* PHASE B: Full 14-Theme Curated Metal Gallery Wall (12s - 16s) */}
      {galleryMix > 0.005 && (
        <AbsoluteFill
          style={{
            opacity: galleryMix,
            padding: "58px 84px 52px",
            display: "flex",
            flexDirection: "column",
            justifyContent: "space-between",
            fontFamily: SF_FONT,
          }}
        >
          {/* Header */}
          <div
            style={{
              display: "flex",
              alignItems: "flex-end",
              justifyContent: "space-between",
              transform: `translateY(${(1 - galleryMix) * 20}px)`,
            }}
          >
            <div>
              <div
                style={{
                  fontSize: 15,
                  fontWeight: 600,
                  letterSpacing: "0.14em",
                  textTransform: "uppercase",
                  color: "rgba(255,255,255,0.48)",
                  marginBottom: 10,
                }}
              >
                CURATED METAL COLLECTION
              </div>
              <div
                style={{
                  fontSize: 56,
                  fontWeight: 600,
                  letterSpacing: "-0.032em",
                  lineHeight: 1.05,
                  color: "#f5f5f7",
                }}
              >
                14 living themes. Every mood, rendered live.
              </div>
            </div>

            <div
              style={{
                display: "flex",
                alignItems: "center",
                gap: 10,
                padding: "10px 20px",
                borderRadius: 999,
                backgroundColor: "rgba(255,255,255,0.08)",
                border: "1px solid rgba(255,255,255,0.16)",
                fontSize: 18,
                color: "rgba(255,255,255,0.88)",
              }}
            >
              <span
                style={{
                  padding: "3px 9px",
                  borderRadius: 999,
                  backgroundColor: "#ffffff",
                  color: "#09090b",
                  fontSize: 12,
                  fontWeight: 700,
                  letterSpacing: "0.04em",
                }}
              >
                FREE
              </span>
              <span>Nocturne Grain &amp; Curl Ink</span>
            </div>
          </div>

          {/* 7 x 2 Curated Theme Grid */}
          <div
            style={{
              display: "grid",
              gridTemplateColumns: "repeat(7, 1fr)",
              gap: 20,
              marginTop: 28,
              flex: 1,
            }}
          >
            {CURATED_THEMES.map((theme, idx) => {
              const col = idx % 7;
              const row = Math.floor(idx / 7);
              // Wave stagger from center outward
              const distFromCenter = Math.abs(col - 3) * 3 + row * 5;
              const cardIn = appleSpring(frame, 360 + distFromCenter, {
                damping: 22,
                stiffness: 145,
              });
              // Subtle living scale drift across the 4-second hold
              const drift = 1 + 0.045 * prog(frame, 360, 600);
              const sheenX = lerp(-140, 260, prog(frame, 375 + idx * 5, 470 + idx * 5));

              return (
                <div
                  key={theme.id}
                  style={{
                    display: "flex",
                    flexDirection: "column",
                    gap: 10,
                    opacity: cardIn,
                    transform: `translateY(${(1 - cardIn) * 34}px) scale(${0.92 + 0.08 * cardIn})`,
                  }}
                >
                  <div
                    style={{
                      position: "relative",
                      flex: 1,
                      borderRadius: 20,
                      overflow: "hidden",
                      boxShadow: theme.isFree
                        ? "0 18px 40px rgba(0,0,0,0.5), inset 0 0 0 1.5px rgba(255,255,255,0.55)"
                        : "0 18px 40px rgba(0,0,0,0.45), inset 0 0 0 1px rgba(255,255,255,0.14)",
                    }}
                  >
                    <Img
                      src={staticFile(`themes/${theme.id}.png`)}
                      style={{
                        width: "100%",
                        height: "100%",
                        objectFit: "cover",
                        transform: `scale(${drift})`,
                      }}
                    />

                    {/* Specular light sweep across tile */}
                    <div
                      style={{
                        position: "absolute",
                        inset: 0,
                        background:
                          "linear-gradient(115deg, transparent 35%, rgba(255,255,255,0.22) 50%, transparent 65%)",
                        transform: `translateX(${sheenX}%)`,
                        pointerEvents: "none",
                      }}
                    />

                    {theme.isFree && (
                      <div
                        style={{
                          position: "absolute",
                          top: 10,
                          right: 10,
                          padding: "4px 9px",
                          borderRadius: 999,
                          backgroundColor: "rgba(255,255,255,0.92)",
                          color: "#0b0b0d",
                          fontSize: 11,
                          fontWeight: 700,
                          letterSpacing: "0.04em",
                        }}
                      >
                        FREE
                      </div>
                    )}
                  </div>

                  <div
                    style={{
                      display: "flex",
                      alignItems: "center",
                      justifyContent: "space-between",
                      padding: "0 2px",
                    }}
                  >
                    <span
                      style={{
                        fontSize: 16,
                        fontWeight: 500,
                        color: "#f4f4f5",
                        letterSpacing: -0.2,
                        whiteSpace: "nowrap",
                        overflow: "hidden",
                        textOverflow: "ellipsis",
                      }}
                    >
                      {theme.title}
                    </span>
                  </div>
                </div>
              );
            })}
          </div>
        </AbsoluteFill>
      )}
    </AbsoluteFill>
  );
};
