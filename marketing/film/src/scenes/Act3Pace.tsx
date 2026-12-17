import React from "react";
import { AbsoluteFill, useCurrentFrame } from "remotion";
import { EditorialCopy } from "../components/EditorialCopy";
import { CheckIcon, RepeatIcon, TagIcon, XIcon } from "../components/FocusIcons";
import { IPhoneFrame } from "../components/IPhoneFrame";
import { LiquidGlassSurface } from "../components/LiquidGlass";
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
import { ACTS } from "../themeData";

/**
 * Act 3 (0:16 - 0:24 | 480 frames):
 * Tactile duration ruler (5-180 min + ∞ Unlimited) on Solar Horizon,
 * followed by Focus Tags and Auto-Repeat Pomodoro cycle highlights.
 */
export const Act3Pace: React.FC = () => {
  const frame = useCurrentFrame();
  const dur = ACTS.pace.duration;

  // Timeline inside Act 3 (0s -> 8s = 0 -> 480f):
  // 0-42f: idle 25:00 -> 48f (16.8s): ruler unfolds
  // 84-166f (17.4-18.75s): scrub 25 -> 45 min
  // 195-272f (19.25-20.55s): scrub 45 -> 0 (∞ Unlimited!)
  // 298-315f: ruler closes, idle returns at 25:00
  // 315f (21.25s): Focus Tag activates ("Work")
  // 381f (22.35s): Auto-Repeat activates
  const rulerOpen =
    appleSpring(frame, 46, { damping: 24, stiffness: 150 }) *
    (1 - easeOutCubic(prog(frame, 294, 314)));

  const scrubUp = easeInOutCubic(prog(frame, 84, 166));
  const scrubToInf = easeInOutCubic(prog(frame, 194, 272));

  // Compute exact continuous ruler position (minutes: 0 = ∞, 5..180 = minutes)
  let rulerPos = 25;
  if (frame < 194) {
    rulerPos = lerp(25, 45, scrubUp);
  } else {
    rulerPos = lerp(45, 0, scrubToInf);
  }

  const isEditing = rulerOpen > 0.05;
  const displayMinutes =
    rulerPos < 2.5 ? 0 : Math.min(180, Math.max(5, Math.round(rulerPos)));
  const isUnlimited = isEditing && displayMinutes === 0;
  const displayText = isEditing
    ? isUnlimited
      ? "∞"
      : `${String(displayMinutes).padStart(2, "0")}:00`
    : "25:00";

  const statusLabel = isEditing
    ? isUnlimited
      ? "Unlimited focus"
      : "Focus duration"
    : undefined;

  // Feature highlights on left & toolbar on phone
  const tagActive = frame >= 315;
  const repeatActive = frame >= 381;
  const tagHighlight = appleSpring(frame, 315, { damping: 24, stiffness: 140 });
  const repeatHighlight = appleSpring(frame, 381, { damping: 24, stiffness: 140 });
  const phoneEnter = appleSpring(frame, 0, { damping: 26, stiffness: 130 });

  // Build authentic tactile minute ruler (matches TimerHomeView.swift -> minuteRuler)
  const tickSpacing = 9.5;
  const rulerW = 216;
  const rulerCenter = rulerW / 2;

  const durationEditor = isEditing ? (
    <div
      style={{
        display: "flex",
        flexDirection: "column",
        alignItems: "center",
        gap: 16,
        opacity: rulerOpen,
        transform: `translateY(${(1 - rulerOpen) * 18}px) scale(${0.94 + 0.06 * rulerOpen})`,
      }}
    >
      {/* Liquid Glass capsule with - | ruler | + */}
      <LiquidGlassSurface
        scheme="dark"
        borderRadius={999}
        style={{
          width: 294,
          height: 60,
          padding: "0 10px",
          display: "flex",
          alignItems: "center",
          justifyContent: "space-between",
          color: "#ffffff",
          boxSizing: "border-box",
        }}
      >
        <span style={{ fontSize: 22, fontWeight: 400, width: 28, textAlign: "center", opacity: isUnlimited ? 0.35 : 0.9 }}>
          −
        </span>

        {/* Masked tick strip */}
        <div
          style={{
            position: "relative",
            width: rulerW,
            height: 46,
            overflow: "hidden",
            WebkitMaskImage:
              "linear-gradient(to right, transparent 0%, black 18%, black 82%, transparent 100%)",
            maskImage:
              "linear-gradient(to right, transparent 0%, black 18%, black 82%, transparent 100%)",
          }}
        >
          {Array.from({ length: 56 }, (_, m) => {
            if (m > 0 && m < 5) return null;
            const x = rulerCenter + (m - rulerPos) * tickSpacing;
            if (x < -16 || x > rulerW + 16) return null;
            const major = m % 5 === 0;
            return (
              <React.Fragment key={m}>
                <div
                  style={{
                    position: "absolute",
                    left: x - 0.75,
                    top: 6,
                    width: 1.5,
                    height: major ? 18 : 9,
                    borderRadius: 1,
                    backgroundColor: "#ffffff",
                    opacity: major ? 0.85 : 0.42,
                  }}
                />
                {major && (
                  <div
                    style={{
                      position: "absolute",
                      left: x,
                      top: 27,
                      transform: "translateX(-50%)",
                      fontSize: m === 0 ? 16 : 11,
                      fontWeight: 500,
                      color: "#ffffff",
                      opacity: 0.92,
                      fontFamily: SF_FONT,
                    }}
                  >
                    {m === 0 ? "∞" : m}
                  </div>
                )}
              </React.Fragment>
            );
          })}

          {/* Center pointer */}
          <div
            style={{
              position: "absolute",
              left: rulerCenter - 1.75,
              top: 3,
              width: 3.5,
              height: 24,
              borderRadius: 2,
              backgroundColor: "#ffffff",
            }}
          />
        </div>

        <span style={{ fontSize: 22, fontWeight: 400, width: 28, textAlign: "center", opacity: 0.9 }}>
          +
        </span>
      </LiquidGlassSurface>

      {/* Cancel / Confirm pills */}
      <div style={{ display: "flex", gap: 16 }}>
        <LiquidGlassSurface
          scheme="dark"
          borderRadius={999}
          style={{
            width: 64,
            height: 44,
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
          }}
        >
          <XIcon size={19} color="#ffffff" />
        </LiquidGlassSurface>
        <LiquidGlassSurface
          scheme="dark"
          borderRadius={999}
          style={{
            width: 64,
            height: 44,
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
          }}
        >
          <CheckIcon size={19} color="#ffffff" />
        </LiquidGlassSurface>
      </div>
    </div>
  ) : undefined;

  const sceneAlpha = sceneFade(frame, dur, 18, 20);

  return (
    <AbsoluteFill
      style={{
        backgroundColor: "#07090e",
        opacity: sceneAlpha,
        overflow: "hidden",
      }}
    >
      {/* Seamless full-bleed horizon glow behind the stage */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "radial-gradient(circle 660px at 75% 54%, rgba(232,168,124,0.18) 0%, rgba(44,68,105,0.14) 44%, transparent 72%)",
        }}
      />

      <div
        style={{
          position: "absolute",
          inset: 0,
          display: "flex",
          alignItems: "center",
          justifyContent: "space-between",
          padding: "0 150px 0 140px",
        }}
      >
        {/* Left: Copy + Interactive feature rows */}
        <div style={{ width: 760, fontFamily: SF_FONT }}>
          <EditorialCopy
            eyebrow="Pace · Tags · Pomodoro"
            headline={"Set your\nown pace."}
            body="Dial 5 to 180 minutes on a tactile ruler, or swipe to ∞ for open-ended count-up sessions."
            frame={frame}
            startFrame={4}
          />

          {/* Synchronized feature cards */}
          <div
            style={{
              marginTop: 40,
              display: "flex",
              flexDirection: "column",
              gap: 16,
              maxWidth: 640,
            }}
          >
            {/* Card 1: Focus Tags */}
            <div
              style={{
                display: "flex",
                alignItems: "center",
                gap: 18,
                padding: "18px 22px",
                borderRadius: 22,
                backgroundColor: tagActive
                  ? "rgba(255,255,255,0.10)"
                  : "rgba(255,255,255,0.04)",
                border: tagActive
                  ? "1px solid rgba(255,255,255,0.28)"
                  : "1px solid rgba(255,255,255,0.09)",
                transform: `scale(${1 + 0.015 * tagHighlight})`,
              }}
            >
              <div
                style={{
                  width: 48,
                  height: 48,
                  borderRadius: 14,
                  backgroundColor: tagActive ? "#ffffff" : "rgba(255,255,255,0.10)",
                  color: tagActive ? "#0b0b0d" : "#ffffff",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  flexShrink: 0,
                }}
              >
                <TagIcon size={22} color={tagActive ? "#0b0b0d" : "#ffffff"} />
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 21, fontWeight: 600, color: "#f5f5f7", letterSpacing: -0.3 }}>
                  Focus Tags
                </div>
                <div style={{ fontSize: 15.5, color: "rgba(245,245,247,0.64)", marginTop: 3 }}>
                  Built-in tags free, plus custom tags with Pro.
                </div>
              </div>
              {tagActive && (
                <div style={{ display: "flex", gap: 6, opacity: tagHighlight }}>
                  {["Work", "Study", "Reading"].map((t, i) => (
                    <span
                      key={t}
                      style={{
                        fontSize: 13,
                        fontWeight: 500,
                        padding: "5px 11px",
                        borderRadius: 999,
                        backgroundColor: i === 0 ? "#ffffff" : "rgba(255,255,255,0.12)",
                        color: i === 0 ? "#09090b" : "#f4f4f5",
                      }}
                    >
                      {t}
                    </span>
                  ))}
                </div>
              )}
            </div>

            {/* Card 2: Auto-Repeat Pomodoro */}
            <div
              style={{
                display: "flex",
                alignItems: "center",
                gap: 18,
                padding: "18px 22px",
                borderRadius: 22,
                backgroundColor: repeatActive
                  ? "rgba(255,255,255,0.10)"
                  : "rgba(255,255,255,0.04)",
                border: repeatActive
                  ? "1px solid rgba(255,255,255,0.28)"
                  : "1px solid rgba(255,255,255,0.09)",
                transform: `scale(${1 + 0.015 * repeatHighlight})`,
              }}
            >
              <div
                style={{
                  width: 48,
                  height: 48,
                  borderRadius: 14,
                  backgroundColor: repeatActive ? "#ffffff" : "rgba(255,255,255,0.10)",
                  color: repeatActive ? "#0b0b0d" : "#ffffff",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  flexShrink: 0,
                }}
              >
                <RepeatIcon size={22} color={repeatActive ? "#0b0b0d" : "#ffffff"} />
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 21, fontWeight: 600, color: "#f5f5f7", letterSpacing: -0.3 }}>
                  Auto-Repeat Pomodoro Cycles
                </div>
                <div style={{ fontSize: 16, color: "rgba(245,245,247,0.64)", marginTop: 3 }}>
                  Alternates focus, short breaks, and long breaks automatically.
                </div>
              </div>
            </div>
          </div>
        </div>

        {/* Right: iPhone with Solar Horizon + Live Tactile Ruler */}
        <div
          style={{
            transform: `translateY(${(1 - phoneEnter) * 36}px)`,
            opacity: phoneEnter,
          }}
        >
          <IPhoneFrame height={870} statusBarScheme="dark">
            <TimerScreen
              themeId="solarHorizon"
              displayText={displayText}
              isUnlimited={isUnlimited}
              statusLabel={statusLabel}
              chromeOpacity={isEditing ? 0 : 1}
              tagLabel={tagActive ? "Work" : undefined}
              autoRepeatActive={repeatActive}
              soundLabel="Clair de Lune"
              customControls={durationEditor}
              videoStartFrom={40}
            />
          </IPhoneFrame>
        </div>
      </div>
    </AbsoluteFill>
  );
};
