import React from "react";
import { Img, OffthreadVideo, staticFile } from "remotion";
import { SF_FONT } from "../motion";
import { THEME_BY_ID } from "../themeData";
import {
  ChevronUpDownIcon,
  PianoKeysIcon,
  PlayTriangleIcon,
  RainCloudIcon,
  RepeatIcon,
  SlidersIcon,
  TagIcon,
} from "./FocusIcons";
import { GlassCountdown, LiquidGlassSurface } from "./LiquidGlass";

interface TimerScreenProps {
  themeId: string;
  displayText?: string;
  isUnlimited?: boolean;
  statusLabel?: string;
  remainingFraction?: number;
  /** 1 = visible idle chrome, 0 = dissolved immersive focus mode */
  chromeOpacity?: number;
  tagLabel?: string;
  autoRepeatActive?: boolean;
  soundLabel?: string;
  soundIcon?: "piano" | "rain";
  playPress?: number;
  themeToast?: string;
  themeToastOpacity?: number;
  /** Use static PNG instead of video when not actively featured */
  staticOnly?: boolean;
  /** Video start offset in frames for subtle variation */
  videoStartFrom?: number;
  /** Render custom lower control (e.g. duration ruler) instead of Play button */
  customControls?: React.ReactNode;
}

/**
 * Canonical recreation of Solem/Views/TimerHomeView.swift driven by
 * real GPU-rendered Metal shader loops from Solem/Rendering/ThemeShaders.metal.
 */
export const TimerScreen: React.FC<TimerScreenProps> = ({
  themeId,
  displayText = "25:00",
  isUnlimited = false,
  statusLabel,
  remainingFraction,
  chromeOpacity = 1,
  tagLabel,
  autoRepeatActive = false,
  soundLabel = "Clair de Lune",
  soundIcon = "piano",
  playPress = 0,
  themeToast,
  themeToastOpacity = 0,
  staticOnly = false,
  videoStartFrom = 0,
  customControls,
}) => {
  const theme = THEME_BY_ID[themeId] ?? THEME_BY_ID.nocturneGrain;
  const scheme = theme.timerScheme;
  const fg = scheme === "dark" ? "#ffffff" : "#0b0b0d";
  const bg = scheme === "dark" ? "#0b0b0d" : "#ffffff";

  return (
    <div
      style={{
        position: "relative",
        width: "100%",
        height: "100%",
        overflow: "hidden",
        fontFamily: SF_FONT,
      }}
    >
      {/* Real live 60fps Metal Shader Background */}
      {!staticOnly && theme.hasPhoneVideo ? (
        <OffthreadVideo
          src={staticFile(`themes/${themeId}-phone.mp4`)}
          startFrom={videoStartFrom}
          muted
          style={{
            position: "absolute",
            inset: 0,
            width: "100%",
            height: "100%",
            objectFit: "cover",
          }}
        />
      ) : (
        <Img
          src={staticFile(`themes/${themeId}.png`)}
          style={{
            position: "absolute",
            inset: 0,
            width: "100%",
            height: "100%",
            objectFit: "cover",
          }}
        />
      )}

      {/* Top Toolbar (Tag · Auto-Repeat · Settings) */}
      <div
        style={{
          position: "absolute",
          top: 64,
          left: 20,
          right: 20,
          display: "flex",
          alignItems: "center",
          justifyContent: "space-between",
          opacity: chromeOpacity,
          transform: `scale(${0.96 + 0.04 * chromeOpacity})`,
          zIndex: 10,
        }}
      >
        {/* Left: Tag button or active tag pill */}
        <LiquidGlassSurface
          scheme={scheme}
          borderRadius={999}
          style={{
            height: 44,
            minWidth: 44,
            padding: tagLabel ? "0 16px" : 0,
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
            gap: 7,
            color: fg,
          }}
        >
          <TagIcon size={18} color={fg} />
          {tagLabel && (
            <span style={{ fontSize: 15, fontWeight: 500, letterSpacing: -0.2 }}>
              {tagLabel}
            </span>
          )}
        </LiquidGlassSurface>

        {/* Right: Auto-Repeat + Settings */}
        <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
          {autoRepeatActive ? (
            <div
              style={{
                width: 44,
                height: 44,
                borderRadius: 999,
                backgroundColor: fg,
                color: bg,
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                boxShadow: "0 8px 20px rgba(0,0,0,0.22)",
              }}
            >
              <RepeatIcon size={18} color={bg} />
            </div>
          ) : (
            <LiquidGlassSurface
              scheme={scheme}
              borderRadius={999}
              style={{
                width: 44,
                height: 44,
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                color: fg,
              }}
            >
              <RepeatIcon size={18} color={fg} />
            </LiquidGlassSurface>
          )}

          <LiquidGlassSurface
            scheme={scheme}
            borderRadius={999}
            style={{
              width: 44,
              height: 44,
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              color: fg,
            }}
          >
            <SlidersIcon size={18} color={fg} />
          </LiquidGlassSurface>
        </div>
      </div>

      {/* Theme Toast when swiping horizontally */}
      {themeToast && themeToastOpacity > 0.01 && (
        <div
          style={{
            position: "absolute",
            top: 120,
            left: "50%",
            transform: `translateX(-50%) scale(${0.94 + 0.06 * themeToastOpacity})`,
            opacity: themeToastOpacity,
            zIndex: 15,
          }}
        >
          <LiquidGlassSurface
            scheme={scheme}
            borderRadius={999}
            style={{
              padding: "7px 16px",
              color: fg,
              fontSize: 14,
              fontWeight: 500,
              letterSpacing: -0.15,
              whiteSpace: "nowrap",
            }}
          >
            {themeToast}
          </LiquidGlassSurface>
        </div>
      )}

      {/* Center Timer Face */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          justifyContent: "center",
          zIndex: 8,
        }}
      >
        {/* Optional status label above countdown */}
        <div
          style={{
            height: 36,
            marginBottom: 12,
            display: "flex",
            alignItems: "flex-end",
            justifyContent: "center",
          }}
        >
          {statusLabel && (
            <span
              style={{
                fontSize: 16,
                fontWeight: 600,
                letterSpacing: -0.2,
                color: fg,
                textShadow:
                  scheme === "dark" ? "0 1px 6px rgba(0,0,0,0.35)" : "none",
              }}
            >
              {statusLabel}
            </span>
          )}
        </div>

        <GlassCountdown
          displayText={displayText}
          scheme={scheme}
          width={290}
          isUnlimited={isUnlimited}
          remainingFraction={remainingFraction}
        />

        {/* Controls slot below timer */}
        <div
          style={{
            marginTop: 32,
            minHeight: 118,
            display: "flex",
            alignItems: "flex-start",
            justifyContent: "center",
          }}
        >
          {customControls ? (
            customControls
          ) : (
            <div
              style={{
                opacity: chromeOpacity,
                transform: `scale(${(0.92 + 0.08 * chromeOpacity) * (1 - playPress * 0.14)})`,
              }}
            >
              <LiquidGlassSurface
                scheme={scheme}
                borderRadius={999}
                style={{
                  width: 56,
                  height: 56,
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  paddingLeft: 3,
                }}
              >
                <PlayTriangleIcon size={21} color={fg} />
              </LiquidGlassSurface>
            </div>
          )}
        </div>
      </div>

      {/* Bottom Soundscape Pill */}
      {!customControls && (
        <div
          style={{
            position: "absolute",
            bottom: 34,
            left: "50%",
            transform: `translateX(-50%) scale(${0.96 + 0.04 * chromeOpacity})`,
            opacity: chromeOpacity,
            zIndex: 10,
          }}
        >
          <LiquidGlassSurface
            scheme={scheme}
            borderRadius={999}
            style={{
              height: 40,
              padding: "0 16px",
              display: "flex",
              alignItems: "center",
              gap: 9,
              color: fg,
              whiteSpace: "nowrap",
            }}
          >
            {soundIcon === "rain" ? (
              <RainCloudIcon size={16} color={fg} />
            ) : (
              <PianoKeysIcon size={16} color={fg} />
            )}
            <span style={{ fontSize: 14, fontWeight: 500, letterSpacing: -0.15 }}>
              {soundLabel}
            </span>
            <span style={{ opacity: 0.55, display: "flex" }}>
              <ChevronUpDownIcon size={13} color={fg} />
            </span>
          </LiquidGlassSurface>
        </div>
      )}
    </div>
  );
};
