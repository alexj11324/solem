import React from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";
import { AppStoreBadge } from "../components/AppStoreBadge";
import {
  appleSpring,
  easeInOutCubic,
  easeOutCubic,
  lerp,
  prog,
  SF_FONT,
} from "../motion";
import { ACTS } from "../themeData";

/**
 * Act 8 (0:55.5 - 1:00 | 270 frames):
 * Closing kinetic tagline ("Make time for focus."), then Solem App Icon + wordmark
 * + "Available on the App Store" badge + getsolem.com, resolving on the 3-note mnemonic.
 */
export const Act8Finale: React.FC = () => {
  const frame = useCurrentFrame();
  const dur = ACTS.finale.duration;

  // Phase 1 (0-115f | 55.5-57.4s): "Make time for focus."
  const words = ["Make", "time", "for", "focus."];
  const taglineExit = easeInOutCubic(prog(frame, 100, 128));

  // Phase 2 (118-270f | 57.5-60.0s): App Icon + Solem + Available on the App Store
  const lockupIn = appleSpring(frame, 118, { damping: 22, stiffness: 125 });
  const badgeIn = appleSpring(frame, 134, { damping: 24, stiffness: 125 });
  const footerIn = easeOutCubic(prog(frame, 146, 174));

  // Clean fade to black on the final 16 frames (59.73s - 60.0s)
  const finalFade = 1 - easeInOutCubic(prog(frame, dur - 18, dur - 2));
  const enterFade = easeOutCubic(prog(frame, 0, 16));

  return (
    <AbsoluteFill
      style={{
        backgroundColor: "#050507",
        opacity: enterFade * finalFade,
        overflow: "hidden",
        fontFamily: SF_FONT,
      }}
    >
      {/* Seamless full-bleed warm golden aura (zero bounding-box clipping) */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "radial-gradient(ellipse 720px 480px at 50% 48%, rgba(255,158,58,0.18) 0%, rgba(110,145,255,0.04) 45%, transparent 75%)",
        }}
      />

      {/* Phase 1: Kinetic Tagline ("Make time for focus.") */}
      {taglineExit < 0.995 && (
        <AbsoluteFill
          style={{
            alignItems: "center",
            justifyContent: "center",
            opacity: 1 - taglineExit,
            transform: `translateY(${lerp(0, -34, taglineExit)}px) scale(${lerp(1, 0.94, taglineExit)})`,
          }}
        >
          <div
            style={{
              display: "flex",
              alignItems: "baseline",
              gap: 28,
              fontSize: 116,
              fontWeight: 600,
              letterSpacing: "-0.04em",
              lineHeight: 1.05,
            }}
          >
            {words.map((w, i) => {
              const wIn = appleSpring(frame, 6 + i * 11, {
                damping: 22,
                stiffness: 150,
              });
              const isFocus = i === words.length - 1;
              return (
                <span
                  key={w}
                  style={{
                    display: "inline-block",
                    opacity: wIn,
                    transform: `translateY(${(1 - wIn) * 44}px)`,
                    ...(isFocus
                      ? {
                          background:
                            "linear-gradient(115deg, #ffd48a 0%, #ff9b30 48%, #ffbe66 100%)",
                          WebkitBackgroundClip: "text",
                          WebkitTextFillColor: "transparent",
                        }
                      : { color: "#f5f5f7" }),
                  }}
                >
                  {w}
                </span>
              );
            })}
          </div>
        </AbsoluteFill>
      )}

      {/* Phase 2: App Icon + Solem + Available on the App Store */}
      {lockupIn > 0.005 && (
        <AbsoluteFill
          style={{
            alignItems: "center",
            justifyContent: "center",
            display: "flex",
            flexDirection: "column",
          }}
        >
          {/* App Icon + Solem Wordmark */}
          <div
            style={{
              display: "flex",
              alignItems: "center",
              gap: 36,
              opacity: lockupIn,
              transform: `translateY(${(1 - lockupIn) * 32}px) scale(${0.92 + 0.08 * lockupIn})`,
            }}
          >
            <div
              style={{
                width: 152,
                height: 152,
                borderRadius: 35,
                overflow: "hidden",
                boxShadow:
                  "0 28px 64px rgba(255,152,48,0.28), 0 12px 28px rgba(0,0,0,0.6), inset 0 0 0 1px rgba(255,255,255,0.22)",
              }}
            >
              <Img
                src={staticFile("brand/AppIcon.png")}
                style={{ width: "100%", height: "100%", objectFit: "cover" }}
              />
            </div>

            <div style={{ display: "flex", flexDirection: "column" }}>
              <span
                style={{
                  fontSize: 112,
                  fontWeight: 600,
                  letterSpacing: "-0.042em",
                  color: "#f5f5f7",
                  lineHeight: 0.96,
                }}
              >
                Solem
              </span>
              <span
                style={{
                  marginTop: 10,
                  fontSize: 24,
                  fontWeight: 400,
                  letterSpacing: "-0.01em",
                  color: "rgba(245,245,247,0.62)",
                }}
              >
                Quiet focus timer for iPhone &amp; iPad
              </span>
            </div>
          </div>

          {/* Available on the App Store Badge */}
          <div
            style={{
              marginTop: 56,
              opacity: badgeIn,
              transform: `translateY(${(1 - badgeIn) * 22}px) scale(${0.95 + 0.05 * badgeIn})`,
            }}
          >
            <AppStoreBadge scale={1.24} />
          </div>

          {/* Quiet Footer */}
          <div
            style={{
              marginTop: 32,
              fontSize: 20,
              fontWeight: 500,
              letterSpacing: "0.02em",
              color: "rgba(245,245,247,0.46)",
              opacity: footerIn,
            }}
          >
            getsolem.com
          </div>
        </AbsoluteFill>
      )}
    </AbsoluteFill>
  );
};
