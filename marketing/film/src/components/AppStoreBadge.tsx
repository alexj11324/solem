import React from "react";
import { SF_FONT } from "../motion";

interface AppStoreBadgeProps {
  scale?: number;
  style?: React.CSSProperties;
}

/**
 * Crisp Apple-style "Available on the App Store" vector badge
 * for the closing Solem lockup.
 */
export const AppStoreBadge: React.FC<AppStoreBadgeProps> = ({
  scale = 1,
  style,
}) => {
  return (
    <div
      style={{
        display: "inline-flex",
        alignItems: "center",
        gap: 14 * scale,
        padding: `${12 * scale}px ${26 * scale}px ${12 * scale}px ${22 * scale}px`,
        borderRadius: 16 * scale,
        backgroundColor: "#0a0a0c",
        border: `${1.5 * scale}px solid rgba(255,255,255,0.28)`,
        boxShadow:
          "0 14px 36px rgba(0,0,0,0.45), inset 0 1px 0 rgba(255,255,255,0.16)",
        fontFamily: SF_FONT,
        color: "#ffffff",
        ...style,
      }}
    >
      {/* Classic Apple glyph silhouette */}
      <svg
        width={30 * scale}
        height={36 * scale}
        viewBox="0 0 24 29"
        fill="none"
        style={{ flexShrink: 0, marginTop: -2 * scale }}
      >
        <path
          d="M19.66 15.32c-.03-2.98 2.43-4.42 2.54-4.49-1.39-2.03-3.54-2.3-4.3-2.33-1.82-.19-3.57 1.08-4.5 1.08-.94 0-2.37-1.06-3.9-1.03-2 .03-3.85 1.17-4.88 2.96-2.09 3.63-.53 9 1.5 11.94.99 1.44 2.18 3.05 3.74 2.99 1.5-.06 2.07-.97 3.88-.97 1.81 0 2.33.97 3.91.94 1.62-.03 2.64-1.46 3.62-2.9 1.15-1.67 1.62-3.29 1.65-3.37-.04-.02-3.23-1.24-3.26-4.82zM16.69 6.53c.82-1 1.38-2.38 1.23-3.77-1.19.05-2.64.8-3.49 1.79-.76.88-1.43 2.29-1.25 3.65 1.33.1 2.69-.68 3.51-1.67z"
          fill="#ffffff"
        />
      </svg>

      <div
        style={{
          display: "flex",
          flexDirection: "column",
          alignItems: "flex-start",
          lineHeight: 1.08,
        }}
      >
        <span
          style={{
            fontSize: 13.5 * scale,
            fontWeight: 500,
            letterSpacing: "0.015em",
            color: "rgba(255,255,255,0.88)",
          }}
        >
          Available on the
        </span>
        <span
          style={{
            fontSize: 27 * scale,
            fontWeight: 600,
            letterSpacing: "-0.025em",
            color: "#ffffff",
            marginTop: 1 * scale,
          }}
        >
          App Store
        </span>
      </div>
    </div>
  );
};
