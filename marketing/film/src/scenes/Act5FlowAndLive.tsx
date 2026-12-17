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
import { ACTS } from "../themeData";

/**
 * Act 5 (0:32 - 0:41 | 540 frames):
 * Phase A (0-270f | 32s-36.5s): Play tap on Nocturne Grain -> controls dissolve away
 *                               ("Stay deep in the flow."), live ticking 25:00 -> 24:58 + 40 marks.
 * Phase B (270-540f | 36.5s-41s): Transitions to Lock Screen Live Activity, Dynamic Island,
 *                                 and Home Screen quick-start widget preview ("Always at a glance.").
 */
export const Act5FlowAndLive: React.FC = () => {
  const frame = useCurrentFrame();
  const dur = ACTS.flowLive.duration;

  // Play press at f=36 (32.6s)
  const playPress =
    easeOutCubic(prog(frame, 30, 36)) * (1 - easeOutCubic(prog(frame, 36, 44)));
  const isRunning = frame >= 36;
  // Authentic slow 0.95s chrome dissolve matching TimerHomeView.swift
  const chromeOpacity = 1 - easeInOutCubic(prog(frame, 38, 95));

  // Countdown ticks smoothly 25:00 -> 24:59 -> 24:58 -> 24:57
  const elapsedRunSec = Math.max(0, Math.floor((frame - 36) / 60));
  const remSec = 1500 - elapsedRunSec;
  const displayClock = `${String(Math.floor(remSec / 60)).padStart(2, "0")}:${String(
    remSec % 60,
  ).padStart(2, "0")}`;
  const remainingFraction = isRunning
    ? Math.max(0.05, 1 - Math.max(0, frame - 36) / 900)
    : undefined;

  // Transition from Phase A (Deep Flow) to Phase B (Live Activity & Dynamic Island) at f=270 (36.5s)
  const phaseBMix = easeInOutCubic(prog(frame, 258, 294));
  const phaseAOpacity = 1 - phaseBMix;

  // Live Activity ticking counters in Phase B
  const liveTick = Math.max(0, Math.floor((frame - 270) / 60));
  const lockSec = 22 * 60 + 55 - liveTick;
  const lockText = `${String(Math.floor(lockSec / 60)).padStart(2, "0")}:${String(
    lockSec % 60,
  ).padStart(2, "0")}`;
  const islandSec = 24 * 60 + 4 - liveTick;
  const islandText = `${String(Math.floor(islandSec / 60)).padStart(2, "0")}:${String(
    islandSec % 60,
  ).padStart(2, "0")}`;

  const lockCardIn = appleSpring(frame, 272, { damping: 24, stiffness: 140 });
  const islandCardIn = appleSpring(frame, 286, { damping: 24, stiffness: 140 });
  const widgetCardIn = appleSpring(frame, 306, { damping: 24, stiffness: 130 });

  const sceneAlpha = sceneFade(frame, dur, 18, 20);

  return (
    <AbsoluteFill
      style={{
        backgroundColor: "#060811",
        opacity: sceneAlpha,
        overflow: "hidden",
      }}
    >
      {/* Seamless full-bleed midnight indigo + warm amber glow matching Nocturne Grain */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "radial-gradient(circle 680px at 75% 52%, rgba(224,168,117,0.18) 0%, rgba(40,56,110,0.20) 44%, transparent 74%)",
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
        {/* Left column: swaps cleanly between Deep Flow copy and Live Activity copy */}
        <div style={{ position: "relative", width: 760, height: 560 }}>
          {phaseAOpacity > 0.01 && (
            <div
              style={{
                position: "absolute",
                inset: 0,
                display: "flex",
                flexDirection: "column",
                justifyContent: "center",
                opacity: phaseAOpacity,
                transform: `translateY(${(1 - phaseAOpacity) * -22}px)`,
              }}
            >
              <EditorialCopy
                eyebrow="Distraction-Free Flow"
                headline={"Stay deep\nin the flow."}
                body="Controls gently fade away the moment you begin—leaving only light, time, and 40 quiet progress marks."
                frame={frame}
                startFrame={4}
                pills={["Auto-Hide Controls", "Keep Screen On", "Gentle Haptics"]}
              />
            </div>
          )}

          {phaseBMix > 0.01 && (
            <div
              style={{
                position: "absolute",
                inset: 0,
                display: "flex",
                flexDirection: "column",
                justifyContent: "center",
                opacity: phaseBMix,
                transform: `translateY(${(1 - phaseBMix) * 24}px)`,
                fontFamily: SF_FONT,
              }}
            >
              <EditorialCopy
                eyebrow="Live Activities & Widgets"
                headline={"Always at\na glance."}
                body="Track countdowns, unlimited sessions, and breaks right on your Lock Screen and Dynamic Island."
                frame={frame}
                startFrame={266}
              />

              {/* Authentic Home Screen Medium Widget Card */}
              <div
                style={{
                  marginTop: 38,
                  maxWidth: 500,
                  padding: "20px 24px",
                  borderRadius: 28,
                  background:
                    "linear-gradient(145deg, rgba(255,255,255,0.11) 0%, rgba(255,255,255,0.05) 100%)",
                  border: "1px solid rgba(255,255,255,0.16)",
                  boxShadow: "0 20px 44px rgba(0,0,0,0.40)",
                  opacity: widgetCardIn,
                  transform: `translateY(${(1 - widgetCardIn) * 20}px)`,
                }}
              >
                <div
                  style={{
                    display: "flex",
                    alignItems: "center",
                    justifyContent: "space-between",
                    marginBottom: 16,
                  }}
                >
                  <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
                    <Img
                      src={staticFile("brand/AppIcon.png")}
                      style={{ width: 26, height: 26, borderRadius: 7 }}
                    />
                    <span
                      style={{
                        fontSize: 15,
                        fontWeight: 600,
                        color: "#f5f5f7",
                        letterSpacing: -0.2,
                      }}
                    >
                      Home Screen Widget
                    </span>
                  </div>
                  <span style={{ fontSize: 13, color: "rgba(255,255,255,0.52)" }}>
                    One-tap start
                  </span>
                </div>

                <div style={{ display: "flex", gap: 10 }}>
                  {[
                    { label: "25 min", active: true },
                    { label: "45 min", active: false },
                    { label: "∞ Open", active: false },
                  ].map((preset) => (
                    <div
                      key={preset.label}
                      style={{
                        flex: 1,
                        height: 46,
                        borderRadius: 15,
                        backgroundColor: preset.active
                          ? "#f5f5f7"
                          : "rgba(255,255,255,0.09)",
                        color: preset.active ? "#09090b" : "#f5f5f7",
                        fontSize: 16,
                        fontWeight: 600,
                        display: "flex",
                        alignItems: "center",
                        justifyContent: "center",
                        letterSpacing: -0.2,
                      }}
                    >
                      {preset.label}
                    </div>
                  ))}
                </div>
              </div>
            </div>
          )}
        </div>

        {/* Right: iPhone transitioning from Nocturne Grain active focus to Lock Screen Live Activity */}
        <IPhoneFrame height={870} statusBarScheme="dark" hideStatusBar={phaseBMix > 0.5}>
          {/* Layer A: Live Nocturne Grain Focus Timer */}
          {phaseAOpacity > 0.01 && (
            <div
              style={{
                position: "absolute",
                inset: 0,
                opacity: phaseAOpacity,
              }}
            >
              <TimerScreen
                themeId="nocturneGrain"
                displayText={displayClock}
                statusLabel={isRunning ? "Focus" : undefined}
                remainingFraction={remainingFraction}
                chromeOpacity={chromeOpacity}
                playPress={playPress}
                soundLabel="Clair de Lune"
                videoStartFrom={30}
              />
            </div>
          )}

          {/* Layer B: Authentic iOS Lock Screen + Dynamic Island (matches 05-live-activity.png) */}
          {phaseBMix > 0.01 && (
            <div
              style={{
                position: "absolute",
                inset: 0,
                opacity: phaseBMix,
                background:
                  "linear-gradient(180deg, #131929 0%, #171e30 42%, #232028 74%, #101219 100%)",
                fontFamily: SF_FONT,
                display: "flex",
                flexDirection: "column",
                alignItems: "center",
                padding: "92px 20px 36px",
                boxSizing: "border-box",
              }}
            >
              {/* Lock screen date & clock */}
              <div
                style={{
                  fontSize: 18,
                  fontWeight: 500,
                  color: "rgba(255,255,255,0.88)",
                  letterSpacing: -0.2,
                }}
              >
                Sunday, December 13
              </div>
              <div
                style={{
                  fontSize: 88,
                  fontWeight: 700,
                  color: "#f5f5f7",
                  lineHeight: 1.02,
                  letterSpacing: -3,
                  marginTop: 4,
                  fontVariantNumeric: "tabular-nums",
                }}
              >
                9:41
              </div>

              {/* Lock Screen Live Activity Card (exact cream + Amber Sun card) */}
              <div
                style={{
                  marginTop: 58,
                  width: "100%",
                  height: 112,
                  borderRadius: 26,
                  backgroundColor: "#f8f3e6",
                  overflow: "hidden",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "space-between",
                  paddingLeft: 22,
                  boxSizing: "border-box",
                  boxShadow: "0 18px 42px rgba(0,0,0,0.42)",
                  opacity: lockCardIn,
                  transform: `translateY(${lerp(28, 0, lockCardIn)}px)`,
                }}
              >
                <div>
                  <div
                    style={{
                      fontSize: 14,
                      fontWeight: 600,
                      color: "#3f2e1f",
                      marginBottom: 2,
                    }}
                  >
                    Focus
                  </div>
                  <div
                    style={{
                      fontSize: 42,
                      fontWeight: 500,
                      color: "#22160c",
                      letterSpacing: -1.4,
                      lineHeight: 1,
                      fontVariantNumeric: "tabular-nums",
                    }}
                  >
                    {lockText}
                  </div>
                </div>

                {/* Glowing Amber Sun right art edge */}
                <div
                  style={{
                    position: "relative",
                    width: 148,
                    height: "100%",
                    overflow: "hidden",
                    WebkitMaskImage:
                      "linear-gradient(to right, transparent 0%, black 28%, black 100%)",
                    maskImage:
                      "linear-gradient(to right, transparent 0%, black 28%, black 100%)",
                  }}
                >
                  <Img
                    src={staticFile("themes/amberSun.png")}
                    style={{
                      width: "100%",
                      height: "100%",
                      objectFit: "cover",
                      transform: "scale(1.35)",
                    }}
                  />
                </div>
              </div>

              {/* Dynamic Island Expanded Capsule */}
              <div
                style={{
                  marginTop: 22,
                  width: "100%",
                  height: 82,
                  borderRadius: 41,
                  backgroundColor: "#0a0a0c",
                  border: "1px solid rgba(255,255,255,0.12)",
                  padding: "0 20px 0 16px",
                  boxSizing: "border-box",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "space-between",
                  boxShadow: "0 20px 44px rgba(0,0,0,0.55)",
                  opacity: islandCardIn,
                  transform: `translateY(${lerp(28, 0, islandCardIn)}px)`,
                }}
              >
                <div style={{ display: "flex", alignItems: "center", gap: 13 }}>
                  <Img
                    src={staticFile("orbs/AmberSunOrb.png")}
                    style={{
                      width: 46,
                      height: 46,
                      borderRadius: "50%",
                      boxShadow: "0 0 18px rgba(255,160,55,0.38)",
                    }}
                  />
                  <div>
                    <div style={{ fontSize: 13, color: "rgba(255,255,255,0.72)", fontWeight: 500 }}>
                      Focus
                    </div>
                    <div
                      style={{
                        fontSize: 25,
                        fontWeight: 600,
                        color: "#f7b355",
                        letterSpacing: -0.6,
                        lineHeight: 1.05,
                        fontVariantNumeric: "tabular-nums",
                      }}
                    >
                      {islandText}
                    </div>
                  </div>
                </div>

                <div style={{ textAlign: "right" }}>
                  <div style={{ fontSize: 12.5, color: "rgba(255,255,255,0.52)" }}>
                    Ends at
                  </div>
                  <div
                    style={{
                      fontSize: 16,
                      fontWeight: 600,
                      color: "#ffffff",
                      marginTop: 2,
                      fontVariantNumeric: "tabular-nums",
                    }}
                  >
                    10:40 PM
                  </div>
                </div>
              </div>

              <div
                style={{
                  marginTop: 16,
                  fontSize: 12.5,
                  color: "rgba(255,255,255,0.44)",
                  letterSpacing: 0.1,
                }}
              >
                Lock Screen &amp; Dynamic Island
              </div>
            </div>
          )}
        </IPhoneFrame>
      </div>
    </AbsoluteFill>
  );
};
