import React from "react";
import { SF_FONT } from "../motion";

export interface GlassSurfaceProps {
  scheme: "light" | "dark";
  borderRadius: number | string;
  style?: React.CSSProperties;
  children?: React.ReactNode;
}

/**
 * Translucent iOS 26 Liquid Glass layer with decoupled backdrop blur and
 * foreground content/specular rim layers so Chromium GPU compositing always
 * paints digits, icons, ticks, and glass highlights deterministically on every frame.
 */
export const LiquidGlassSurface: React.FC<GlassSurfaceProps> = ({
  scheme,
  borderRadius,
  style,
  children,
}) => {
  const isLight = scheme === "light";
  const {
    position,
    width,
    height,
    minWidth,
    minHeight,
    padding,
    paddingLeft,
    paddingRight,
    paddingTop,
    paddingBottom,
    boxSizing,
    ...innerStyle
  } = style ?? {};

  return (
    <div
      style={{
        position: position ?? "relative",
        width,
        height,
        minWidth,
        minHeight,
        borderRadius,
        isolation: "isolate",
        boxSizing: boxSizing ?? "border-box",
      }}
    >
      {/* Back layer: frosted glass fill + backdrop blur (no mutating children) */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          borderRadius,
          background: isLight
            ? "linear-gradient(160deg, rgba(255,255,255,0.62) 0%, rgba(255,255,255,0.34) 100%)"
            : "linear-gradient(160deg, rgba(255,255,255,0.22) 0%, rgba(255,255,255,0.10) 100%)",
          backdropFilter: "blur(18px) saturate(155%)",
          WebkitBackdropFilter: "blur(18px) saturate(155%)",
          pointerEvents: "none",
          zIndex: 0,
        }}
      />

      {/* Specular optical glass rim border on independent composited layer */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          borderRadius,
          boxShadow: isLight
            ? "inset 0 1.2px 0 rgba(255,255,255,0.92), inset 0 -1px 0 rgba(0,0,0,0.06), inset 0 0 0 1px rgba(255,255,255,0.62), 0 10px 28px rgba(0,0,0,0.08)"
            : "inset 0 1.2px 0 rgba(255,255,255,0.48), inset 0 -1px 0 rgba(255,255,255,0.10), inset 0 0 0 1px rgba(255,255,255,0.28), 0 12px 30px rgba(0,0,0,0.28)",
          pointerEvents: "none",
          transform: "translateZ(0)",
          zIndex: 1,
        }}
      />

      {/* Foreground content layer decoupled from backdrop-filter */}
      <div
        style={{
          position: "relative",
          width: width !== undefined ? "100%" : undefined,
          height: height !== undefined ? "100%" : undefined,
          minWidth,
          minHeight,
          padding,
          paddingLeft,
          paddingRight,
          paddingTop,
          paddingBottom,
          boxSizing: "border-box",
          transform: "translateZ(0)",
          zIndex: 2,
          ...innerStyle,
        }}
      >
        {children}
      </div>
    </div>
  );
};

interface GlassCountdownProps {
  displayText: string;
  scheme: "light" | "dark";
  width: number;
  remainingFraction?: number;
  isUnlimited?: boolean;
}

/**
 * Pixel-accurate recreation of Solem/Views/LiquidGlass.swift -> GlassCountdown,
 * including the 40 retiring progress ticks along the lower edge when running.
 */
export const GlassCountdown: React.FC<GlassCountdownProps> = ({
  displayText,
  scheme,
  width,
  remainingFraction,
  isUnlimited = false,
}) => {
  const height = width * 0.4;
  const radius = width * 0.165;
  const fg = scheme === "dark" ? "#ffffff" : "#0b0b0d";
  const filledTicks =
    remainingFraction !== undefined
      ? Math.ceil(Math.max(0, Math.min(1, remainingFraction)) * 40)
      : 0;

  return (
    <LiquidGlassSurface
      scheme={scheme}
      borderRadius={radius}
      style={{
        position: "relative",
        width,
        height,
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
      }}
    >
      <span
        style={{
          fontFamily: SF_FONT,
          fontSize: isUnlimited ? width * 0.36 : width * 0.312,
          fontWeight: 300,
          color: fg,
          fontVariantNumeric: "tabular-nums",
          letterSpacing: isUnlimited ? 0 : -width * 0.008,
          lineHeight: 1,
          marginTop: remainingFraction !== undefined ? -height * 0.04 : 0,
        }}
      >
        {displayText}
      </span>

      {remainingFraction !== undefined && (
        <div
          style={{
            position: "absolute",
            bottom: width * 0.042,
            width: width * 0.74,
            height: width * 0.023,
            display: "flex",
            alignItems: "center",
            justifyContent: "space-between",
          }}
        >
          {Array.from({ length: 40 }).map((_, idx) => (
            <div
              key={idx}
              style={{
                width: Math.max(1.5, width * 0.0085),
                height: "100%",
                borderRadius: 99,
                backgroundColor: fg,
                opacity: idx < filledTicks ? 0.85 : 0.2,
              }}
            />
          ))}
        </div>
      )}
    </LiquidGlassSurface>
  );
};
