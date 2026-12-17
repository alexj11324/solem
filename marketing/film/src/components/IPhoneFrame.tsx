import React from "react";
import { SF_FONT } from "../motion";

interface IPhoneFrameProps {
  /** Total height of the rendered device in px; width scales strictly to iPhone 17 Pro proportions. */
  height?: number;
  statusBarScheme?: "light" | "dark";
  hideStatusBar?: boolean;
  hideDynamicIsland?: boolean;
  children: React.ReactNode;
  style?: React.CSSProperties;
}

/**
 * High-craft iPhone 17 Pro hardware bezel with titanium edge highlight,
 * authentic Dynamic Island, 9:41 status bar, and continuous corner geometry.
 * Screen aspect ratio matches 1206 x 2622 (0.45995).
 */
export const IPhoneFrame: React.FC<IPhoneFrameProps> = ({
  height = 840,
  statusBarScheme = "dark",
  hideStatusBar = false,
  hideDynamicIsland = false,
  children,
  style,
}) => {
  const bezel = Math.round(height * 0.0155);
  const screenH = height - bezel * 2;
  const screenW = Math.round(screenH * (1206 / 2622));
  const width = screenW + bezel * 2;
  const outerRadius = Math.round(width * 0.165);
  const innerRadius = Math.max(24, outerRadius - bezel + 2);
  const islandW = Math.round(screenW * 0.295);
  const islandH = Math.round(screenH * 0.0365);
  const islandTop = Math.round(screenH * 0.0165);
  const ink = statusBarScheme === "dark" ? "#ffffff" : "#111113";
  const fontSize = Math.round(screenW * 0.041);

  return (
    <div
      style={{
        position: "relative",
        width,
        height,
        borderRadius: outerRadius,
        background:
          "linear-gradient(145deg, #3c3e44 0%, #1b1c20 26%, #121316 74%, #2f3138 100%)",
        padding: bezel,
        boxSizing: "border-box",
        boxShadow:
          "0 44px 110px rgba(0,0,0,0.62), 0 12px 32px rgba(0,0,0,0.42), inset 0 0 0 1.5px rgba(255,255,255,0.22), inset 0 1px 0 rgba(255,255,255,0.34)",
        ...style,
      }}
    >
      {/* Inner screen aperture */}
      <div
        style={{
          position: "relative",
          width: screenW,
          height: screenH,
          borderRadius: innerRadius,
          overflow: "hidden",
          backgroundColor: "#06070a",
          boxShadow: "inset 0 0 0 1px rgba(0,0,0,0.65)",
        }}
      >
        {children}

        {/* Status Bar (9:41) */}
        {!hideStatusBar && (
          <div
            style={{
              position: "absolute",
              top: Math.round(screenH * 0.021),
              left: 0,
              right: 0,
              padding: `0 ${Math.round(screenW * 0.078)}px`,
              display: "flex",
              alignItems: "center",
              justifyContent: "space-between",
              color: ink,
              fontFamily: SF_FONT,
              fontSize,
              fontWeight: 600,
              letterSpacing: -0.2,
              pointerEvents: "none",
              zIndex: 40,
            }}
          >
            <span>9:41</span>
            <div style={{ display: "flex", alignItems: "center", gap: 6 }}>
              {/* Cellular bars */}
              <svg width={Math.round(fontSize * 1.15)} height={Math.round(fontSize * 0.8)} viewBox="0 0 18 12">
                <rect x="0" y="7" width="3" height="5" rx="1" fill={ink} />
                <rect x="4.5" y="5" width="3" height="7" rx="1" fill={ink} />
                <rect x="9" y="2.5" width="3" height="9.5" rx="1" fill={ink} />
                <rect x="13.5" y="0" width="3" height="12" rx="1" fill={ink} />
              </svg>
              {/* Wi-Fi */}
              <svg width={Math.round(fontSize * 1.05)} height={Math.round(fontSize * 0.8)} viewBox="0 0 16 12">
                <path
                  d="M8 9.6a1.4 1.4 0 1 1 0 2.4 1.4 1.4 0 0 1 0-2.4zm-3.2-2.2a4.6 4.6 0 0 1 6.4 0 .85.85 0 0 1-1.2 1.2 2.9 2.9 0 0 0-4 0 .85.85 0 0 1-1.2-1.2zm-2.8-2.8a8.6 8.6 0 0 1 12 0 .85.85 0 0 1-1.2 1.2 6.9 6.9 0 0 0-9.6 0 .85.85 0 0 1-1.2-1.2z"
                  fill={ink}
                />
              </svg>
              {/* Battery */}
              <svg width={Math.round(fontSize * 1.55)} height={Math.round(fontSize * 0.82)} viewBox="0 0 26 13">
                <rect
                  x="0.8"
                  y="0.8"
                  width="21.4"
                  height="11.4"
                  rx="3.4"
                  stroke={ink}
                  strokeOpacity="0.45"
                  strokeWidth="1.2"
                  fill="none"
                />
                <rect x="2.5" y="2.5" width="18" height="8" rx="1.8" fill={ink} />
                <path d="M23.6 4.4v4.2a1.6 1.6 0 0 0 0-4.2z" fill={ink} fillOpacity="0.45" />
              </svg>
            </div>
          </div>
        )}

        {/* Dynamic Island pill */}
        {!hideDynamicIsland && (
          <div
            style={{
              position: "absolute",
              top: islandTop,
              left: "50%",
              transform: "translateX(-50%)",
              width: islandW,
              height: islandH,
              borderRadius: islandH / 2,
              backgroundColor: "#040406",
              boxShadow: "inset 0 0 0 1px rgba(255,255,255,0.06)",
              zIndex: 45,
            }}
          />
        )}

        {/* Home indicator bar */}
        <div
          style={{
            position: "absolute",
            bottom: Math.round(screenH * 0.011),
            left: "50%",
            transform: "translateX(-50%)",
            width: Math.round(screenW * 0.35),
            height: Math.max(4, Math.round(screenH * 0.0055)),
            borderRadius: 99,
            backgroundColor:
              statusBarScheme === "dark"
                ? "rgba(255,255,255,0.72)"
                : "rgba(0,0,0,0.42)",
            zIndex: 45,
          }}
        />
      </div>
    </div>
  );
};
