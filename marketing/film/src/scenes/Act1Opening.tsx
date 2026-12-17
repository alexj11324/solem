import React from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";
import { EditorialCopy } from "../components/EditorialCopy";
import { IPhoneFrame } from "../components/IPhoneFrame";
import { TimerScreen } from "../components/TimerScreen";
import {
  appleSpring,
  easeInOutCubic,
  easeOutCubic,
  easeOutQuart,
  lerp,
  prog,
  sceneFade,
  SF_FONT,
} from "../motion";
import { ACTS } from "../themeData";

/**
 * Act 1 (0:00 - 0:06 | 360 frames):
 * Two glowing Solem orbs sweep into the colon of 25:00, then pull back into the
 * live iPhone 17 Pro running Amber Sun with iOS 26 Liquid Glass.
 */
export const Act1Opening: React.FC = () => {
  const frame = useCurrentFrame();
  const dur = ACTS.opening.duration;

  // Phase 1: Orbs converge into colon (0 -> 96f = 1.6s)
  const converge = easeInOutCubic(prog(frame, 10, 96));
  const digitsIn = easeOutQuart(prog(frame, 76, 112));

  // Phase 2: Pull back from macro 25:00 into full split-stage iPhone reveal (132f -> 200f)
  const reveal = appleSpring(frame, 134, { damping: 24, stiffness: 115 });
  const macroFade = 1 - easeOutCubic(prog(frame, 130, 168));
  const phoneIn = appleSpring(frame, 144, { damping: 24, stiffness: 120 });

  // Orbit geometry for the two signature fluted orbs
  const angle = lerp(-0.5, Math.PI * 1.5, converge);
  const orbDist = lerp(310, 48, converge);
  const orbSize = lerp(210, 26, converge);
  const orbAlpha = easeOutCubic(prog(frame, 4, 26)) * macroFade;

  const sceneOut = sceneFade(frame, dur, 1, 20);

  return (
    <AbsoluteFill
      style={{
        backgroundColor: "#050507",
        opacity: sceneOut,
        overflow: "hidden",
      }}
    >
      {/* Seamless full-bleed warm ambient aura behind the phone stage */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "radial-gradient(circle 680px at 76% 52%, rgba(255,165,68,0.20) 0%, rgba(255,140,42,0.06) 42%, rgba(5,5,7,0) 72%)",
          opacity: reveal,
        }}
      />

      {/* Phase 1: Macro Orbs -> 25:00 Colon Overture */}
      {macroFade > 0.005 && (
        <AbsoluteFill
          style={{
            alignItems: "center",
            justifyContent: "center",
            opacity: macroFade,
            transform: `scale(${lerp(1, 0.52, 1 - macroFade)})`,
          }}
        >
          {/* 25 : 00 digits */}
          <div
            style={{
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              fontFamily: SF_FONT,
              fontSize: 228,
              fontWeight: 200,
              color: "#f5f5f7",
              letterSpacing: -10,
              fontVariantNumeric: "tabular-nums",
              opacity: digitsIn,
              transform: `scale(${0.92 + 0.08 * digitsIn})`,
            }}
          >
            <span style={{ marginRight: 68 }}>25</span>
            <span style={{ marginLeft: 68 }}>00</span>
          </div>

          {/* Two luminous orbs converging into the colon beads */}
          {[0, 1].map((idx) => {
            const sign = idx === 0 ? -1 : 1;
            const a = angle + (idx === 1 ? Math.PI : 0);
            const x = Math.cos(a) * orbDist;
            const y = Math.sin(a) * orbDist;
            const src =
              idx === 0
                ? staticFile("orbs/AmberSunOrb.png")
                : staticFile("orbs/WaterOrb.png");

            return (
              <div
                key={idx}
                style={{
                  position: "absolute",
                  width: orbSize,
                  height: orbSize,
                  transform: `translate(${x}px, ${y}px) rotate(${sign * (1 - converge) * 55}deg)`,
                  opacity: orbAlpha,
                  filter: `drop-shadow(0 0 ${lerp(42, 10, converge)}px ${
                    idx === 0
                      ? "rgba(255,165,58,0.48)"
                      : "rgba(110,165,255,0.42)"
                  })`,
                }}
              >
                <Img
                  src={src}
                  style={{
                    width: "100%",
                    height: "100%",
                    borderRadius: "50%",
                    objectFit: "cover",
                  }}
                />
              </div>
            );
          })}
        </AbsoluteFill>
      )}

      {/* Phase 2: Split-Stage Hero — Editorial Copy + Live iPhone (Amber Sun) */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          display: "flex",
          alignItems: "center",
          justifyContent: "space-between",
          padding: "0 150px 0 140px",
          opacity: phoneIn,
        }}
      >
        <div style={{ width: 760 }}>
          <EditorialCopy
            eyebrow="Solem · iPhone & iPad"
            headline={"A quieter space\nto focus."}
            body="A calm, native focus timer shaped by live Metal shaders, curated soundscapes, and Liquid Glass."
            frame={frame}
            startFrame={158}
            pills={["SwiftUI & Metal", "iOS 26 Liquid Glass", "No Account"]}
          />
        </div>

        <div
          style={{
            transform: `translateY(${(1 - phoneIn) * 64}px) scale(${0.92 + 0.08 * phoneIn})`,
            opacity: phoneIn,
          }}
        >
          <IPhoneFrame height={870} statusBarScheme="light">
            <TimerScreen
              themeId="amberSun"
              displayText="25:00"
              soundLabel="Clair de Lune"
              soundIcon="piano"
              videoStartFrom={0}
            />
          </IPhoneFrame>
        </div>
      </div>
    </AbsoluteFill>
  );
};
