import React from "react";
import { appleSpring, easeOutCubic, prog, SF_FONT } from "../motion";

interface EditorialCopyProps {
  eyebrow?: string;
  headline: string;
  body: string;
  frame: number;
  startFrame?: number;
  align?: "left" | "center";
  theme?: "dark" | "light";
  maxWidth?: number;
  pills?: string[];
}

/**
 * Clean Apple-style keynote typography block: tight negative tracking on display headlines,
 * relaxed body leading, and restrained lead -> support overlap choreography.
 */
export const EditorialCopy: React.FC<EditorialCopyProps> = ({
  eyebrow,
  headline,
  body,
  frame,
  startFrame = 0,
  align = "left",
  theme = "dark",
  maxWidth = 680,
  pills,
}) => {
  const lead = appleSpring(frame, startFrame, { damping: 24, stiffness: 130 });
  const support = appleSpring(frame, startFrame + 8, { damping: 26, stiffness: 125 });
  const pillAlpha = easeOutCubic(prog(frame, startFrame + 16, startFrame + 36));

  const fg = theme === "dark" ? "#f5f5f7" : "#111114";
  const muted = theme === "dark" ? "rgba(245,245,247,0.68)" : "rgba(17,17,20,0.62)";
  const eyebrowColor = theme === "dark" ? "rgba(245,245,247,0.52)" : "rgba(17,17,20,0.50)";

  return (
    <div
      style={{
        maxWidth,
        textAlign: align,
        fontFamily: SF_FONT,
        display: "flex",
        flexDirection: "column",
        alignItems: align === "center" ? "center" : "flex-start",
      }}
    >
      {eyebrow && (
        <div
          style={{
            fontSize: 16,
            fontWeight: 600,
            letterSpacing: "0.14em",
            textTransform: "uppercase",
            color: eyebrowColor,
            marginBottom: 18,
            opacity: lead,
            transform: `translateY(${(1 - lead) * 14}px)`,
          }}
        >
          {eyebrow}
        </div>
      )}

      <div
        style={{
          fontSize: 74,
          fontWeight: 600,
          lineHeight: 1.05,
          letterSpacing: "-0.036em",
          color: fg,
          opacity: lead,
          transform: `translateY(${(1 - lead) * 26}px)`,
          whiteSpace: "pre-line",
        }}
      >
        {headline}
      </div>

      <div
        style={{
          marginTop: 24,
          fontSize: 28,
          fontWeight: 400,
          lineHeight: 1.38,
          letterSpacing: "-0.012em",
          color: muted,
          maxWidth: maxWidth - 40,
          opacity: support,
          transform: `translateY(${(1 - support) * 18}px)`,
        }}
      >
        {body}
      </div>

      {pills && pills.length > 0 && (
        <div
          style={{
            marginTop: 32,
            display: "flex",
            flexWrap: "wrap",
            justifyContent: align === "center" ? "center" : "flex-start",
            gap: 12,
            opacity: pillAlpha,
            transform: `translateY(${(1 - pillAlpha) * 10}px)`,
          }}
        >
          {pills.map((label) => (
            <div
              key={label}
              style={{
                padding: "10px 20px",
                borderRadius: 999,
                fontSize: 18,
                fontWeight: 500,
                letterSpacing: "-0.01em",
                color: theme === "dark" ? "#e4e4e7" : "#18181b",
                backgroundColor:
                  theme === "dark"
                    ? "rgba(255,255,255,0.08)"
                    : "rgba(0,0,0,0.05)",
                border:
                  theme === "dark"
                    ? "1px solid rgba(255,255,255,0.14)"
                    : "1px solid rgba(0,0,0,0.09)",
              }}
            >
              {label}
            </div>
          ))}
        </div>
      )}
    </div>
  );
};
