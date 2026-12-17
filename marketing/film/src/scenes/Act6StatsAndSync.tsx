import React from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";
import { EditorialCopy } from "../components/EditorialCopy";
import { CloudIcon } from "../components/FocusIcons";
import { IPhoneFrame } from "../components/IPhoneFrame";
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

const WEEK_BARS = [
  { day: "Mon", minutes: 26, grad: "linear-gradient(180deg, #ff9f2e 0%, #f97316 100%)" },
  { day: "Tue", minutes: 74, grad: "linear-gradient(180deg, #ff2d6a 0%, #e11d48 100%)" },
  { day: "Wed", minutes: 26, grad: "linear-gradient(180deg, #38bdf8 0%, #0284c7 100%)" },
  { day: "Thu", minutes: 100, grad: "linear-gradient(180deg, #ff9914 0%, #ea580c 100%)" },
  { day: "Fri", minutes: 26, grad: "linear-gradient(180deg, #ffa033 0%, #ea580c 100%)" },
  { day: "Sat", minutes: 0, grad: "transparent" },
  { day: "Sun", minutes: 0, grad: "transparent" },
];

const TAG_ROWS = [
  { name: "Work", color: "#2563eb", thisWeek: "2h 15m", lastWeek: "1h 55m" },
  { name: "Study", color: "#14b8a6", thisWeek: "1h 12m", lastWeek: "1h 05m" },
  { name: "Reading", color: "#f97316", thisWeek: "45m", lastWeek: "40m" },
];

const PEAK_HOURS = [
  { label: "8a", pct: 0.28 },
  { label: "9a", pct: 0.56 },
  { label: "10a", pct: 1.0, peak: true },
  { label: "11a", pct: 0.84, peak: true },
  { label: "1p", pct: 0.42 },
  { label: "3p", pct: 0.62 },
  { label: "8p", pct: 0.35 },
];

/**
 * Act 6 (0:41 - 0:49 | 480 frames):
 * Crisp sunlit light-surface stage showcasing Solem's full Stats page
 * (Day/Week/Month/Year, animated bar chart, tag comparison, and smooth scroll
 * down to Peak focus hours) paired with Private iCloud Sync & Apple Health cards.
 */
export const Act6StatsAndSync: React.FC = () => {
  const frame = useCurrentFrame();
  const dur = ACTS.statsSync.duration;

  const phoneIn = appleSpring(frame, 2, { damping: 24, stiffness: 135 });
  // Smooth internal scroll inside Stats sheet to reveal Peak focus hours (f=195 -> 280)
  const scrollY = lerp(0, -230, easeInOutCubic(prog(frame, 195, 280)));

  // Animated count-up for "4 hrs, 12 min"
  const metricProg = easeOutCubic(prog(frame, 28, 95));
  const totalMins = Math.round(252 * metricProg);
  const hrs = Math.floor(totalMins / 60);
  const mins = totalMins % 60;

  // Sync & Health cards animate on cues at 45.5s (f=270) & 46.2s (f=312)
  const icloudIn = appleSpring(frame, 270, { damping: 22, stiffness: 140 });
  const healthIn = appleSpring(frame, 312, { damping: 22, stiffness: 140 });

  const sceneAlpha = sceneFade(frame, dur, 18, 20);

  return (
    <AbsoluteFill
      style={{
        backgroundColor: "#f4f5f7",
        opacity: sceneAlpha,
        overflow: "hidden",
      }}
    >
      {/* Seamless luminous gradient backdrop */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background:
            "radial-gradient(circle 720px at 78% 36%, rgba(255,153,20,0.11) 0%, rgba(56,189,248,0.07) 44%, transparent 72%)",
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
        {/* Left: Editorial Copy + iCloud Sync & Apple Health Cards */}
        <div style={{ width: 760, fontFamily: SF_FONT }}>
          <EditorialCopy
            eyebrow="Stats · Sync · Health"
            headline={"Know your\npeak hours."}
            body="See your focus add up across Day, Week, Month, and Year—compare time by tag and discover when you focus best."
            frame={frame}
            startFrame={4}
            theme="light"
          />

          {/* Ecosystem Integration Cards (Private iCloud Sync + Apple Health) */}
          <div
            style={{
              marginTop: 40,
              display: "flex",
              flexDirection: "column",
              gap: 16,
              maxWidth: 630,
            }}
          >
            {/* Private iCloud Sync */}
            <div
              style={{
                display: "flex",
                alignItems: "center",
                gap: 18,
                padding: "18px 22px",
                borderRadius: 24,
                backgroundColor: "#ffffff",
                boxShadow:
                  "0 12px 32px rgba(0,0,0,0.06), inset 0 0 0 1px rgba(0,0,0,0.05)",
                opacity: icloudIn,
                transform: `translateY(${(1 - icloudIn) * 26}px)`,
              }}
            >
              <div
                style={{
                  width: 52,
                  height: 52,
                  borderRadius: 15,
                  background: "linear-gradient(145deg, #38bdf8 0%, #0284c7 100%)",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  flexShrink: 0,
                  boxShadow: "0 8px 18px rgba(2,132,199,0.28)",
                }}
              >
                <CloudIcon size={28} color="#ffffff" />
              </div>
              <div>
                <div style={{ fontSize: 21, fontWeight: 600, color: "#111114", letterSpacing: -0.3 }}>
                  Private iCloud Sync
                </div>
                <div style={{ fontSize: 16, color: "#63636a", marginTop: 3 }}>
                  Sync focus records, tags &amp; preferences across iPhone and iPad.
                </div>
              </div>
            </div>

            {/* Apple Health Mindful Minutes */}
            <div
              style={{
                display: "flex",
                alignItems: "center",
                gap: 18,
                padding: "18px 22px",
                borderRadius: 24,
                backgroundColor: "#ffffff",
                boxShadow:
                  "0 12px 32px rgba(0,0,0,0.06), inset 0 0 0 1px rgba(0,0,0,0.05)",
                opacity: healthIn,
                transform: `translateY(${(1 - healthIn) * 26}px)`,
              }}
            >
              <div
                style={{
                  width: 52,
                  height: 52,
                  borderRadius: 15,
                  backgroundColor: "#fff1f2",
                  border: "1px solid rgba(244,63,94,0.15)",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  flexShrink: 0,
                }}
              >
                <Img
                  src={staticFile("brand/AppleHealth.png")}
                  style={{ width: 34, height: 34, objectFit: "contain" }}
                />
              </div>
              <div>
                <div style={{ fontSize: 21, fontWeight: 600, color: "#111114", letterSpacing: -0.3 }}>
                  Apple Health Mindful Minutes
                </div>
                <div style={{ fontSize: 16, color: "#63636a", marginTop: 3 }}>
                  Save completed focus sessions automatically, excluding breaks.
                </div>
              </div>
            </div>
          </div>
        </div>

        {/* Right: iPhone displaying authentic Solem Stats Screen (07-stats.png) */}
        <div
          style={{
            transform: `translateY(${(1 - phoneIn) * 44}px)`,
            opacity: phoneIn,
          }}
        >
          <IPhoneFrame height={870} statusBarScheme="dark">
            {/* Dark header peeking behind native sheet just like 07-stats.png */}
            <div
              style={{
                position: "absolute",
                inset: 0,
                backgroundColor: "#0e1730",
              }}
            />

            {/* Main white Stats Sheet */}
            <div
              style={{
                position: "absolute",
                left: 0,
                right: 0,
                top: 52,
                bottom: 0,
                backgroundColor: "#ffffff",
                borderTopLeftRadius: 34,
                borderTopRightRadius: 34,
                fontFamily: SF_FONT,
                color: "#111114",
                overflow: "hidden",
                display: "flex",
                flexDirection: "column",
              }}
            >
              {/* Sticky Top Title + Period Segmented Picker */}
              <div
                style={{
                  padding: "24px 18px 12px",
                  backgroundColor: "#ffffff",
                  zIndex: 5,
                }}
              >
                <div
                  style={{
                    fontSize: 30,
                    fontWeight: 700,
                    letterSpacing: -0.8,
                    marginBottom: 14,
                  }}
                >
                  Stats
                </div>

                {/* Day · Week · Month · Year segmented bar */}
                <div
                  style={{
                    display: "grid",
                    gridTemplateColumns: "repeat(4, 1fr)",
                    padding: 3,
                    borderRadius: 999,
                    backgroundColor: "#efeff2",
                    fontSize: 12.5,
                    fontWeight: 500,
                  }}
                >
                  {["Day", "Week", "Month", "Year"].map((p) => (
                    <div
                      key={p}
                      style={{
                        textAlign: "center",
                        padding: "6px 0",
                        borderRadius: 999,
                        backgroundColor: p === "Week" ? "#ffffff" : "transparent",
                        color: p === "Week" ? "#111114" : "#52525b",
                        fontWeight: p === "Week" ? 600 : 500,
                        boxShadow:
                          p === "Week" ? "0 1px 4px rgba(0,0,0,0.08)" : "none",
                      }}
                    >
                      {p}
                    </div>
                  ))}
                </div>
              </div>

              {/* Scrollable Stats Body */}
              <div
                style={{
                  flex: 1,
                  overflow: "hidden",
                  padding: "4px 18px 28px",
                }}
              >
                <div style={{ transform: `translateY(${scrollY}px)` }}>
                  {/* Date range selector */}
                  <div
                    style={{
                      display: "flex",
                      alignItems: "center",
                      justifyContent: "space-between",
                      padding: "6px 4px 12px",
                      fontSize: 13.5,
                      fontWeight: 600,
                      color: "#18181b",
                    }}
                  >
                    <span style={{ color: "#a1a1aa", fontSize: 16 }}>‹</span>
                    <span>7–13 Dec 2026</span>
                    <span style={{ color: "#a1a1aa", fontSize: 16 }}>›</span>
                  </div>

                  {/* Hero Totals */}
                  <div
                    style={{
                      fontSize: 28,
                      fontWeight: 700,
                      letterSpacing: -0.7,
                      fontVariantNumeric: "tabular-nums",
                    }}
                  >
                    {hrs} hrs, {mins} min
                  </div>
                  <div style={{ fontSize: 13.5, color: "#71717a", marginTop: 2 }}>
                    10 sessions
                  </div>

                  {/* Weekly Bar Chart */}
                  <div
                    style={{
                      position: "relative",
                      marginTop: 18,
                      height: 168,
                      display: "flex",
                      flexDirection: "column",
                      justifyContent: "space-between",
                      paddingRight: 36,
                    }}
                  >
                    {["100m", "75m", "50m", "25m", "0m"].map((tick) => (
                      <div
                        key={tick}
                        style={{
                          position: "relative",
                          borderTop: "1px dashed rgba(0,0,0,0.10)",
                          width: "100%",
                        }}
                      >
                        <span
                          style={{
                            position: "absolute",
                            right: -34,
                            top: -7,
                            fontSize: 10,
                            color: "#a1a1aa",
                            fontVariantNumeric: "tabular-nums",
                          }}
                        >
                          {tick}
                        </span>
                      </div>
                    ))}

                    {/* Bars overlay */}
                    <div
                      style={{
                        position: "absolute",
                        left: 6,
                        right: 42,
                        top: 0,
                        bottom: 0,
                        display: "grid",
                        gridTemplateColumns: "repeat(7, 1fr)",
                        alignItems: "end",
                        gap: 10,
                      }}
                    >
                      {WEEK_BARS.map((bar, i) => {
                        // Sync bar rise to Rhodes arpeggio at 42.0s (60f) + i * 21f
                        const grow = appleSpring(frame, 58 + i * 16, {
                          damping: 20,
                          stiffness: 155,
                        });
                        const hPct = bar.minutes * grow;
                        return (
                          <div
                            key={bar.day}
                            style={{
                              height: "100%",
                              display: "flex",
                              alignItems: "flex-end",
                              justifyContent: "center",
                            }}
                          >
                            {bar.minutes > 0 && (
                              <div
                                style={{
                                  width: "100%",
                                  height: `${hPct}%`,
                                  borderRadius: "7px 7px 3px 3px",
                                  background: bar.grad,
                                }}
                              />
                            )}
                          </div>
                        );
                      })}
                    </div>
                  </div>

                  {/* Weekday labels */}
                  <div
                    style={{
                      display: "grid",
                      gridTemplateColumns: "repeat(7, 1fr)",
                      gap: 10,
                      paddingLeft: 6,
                      paddingRight: 42,
                      marginTop: 7,
                      fontSize: 10.5,
                      color: "#71717a",
                      textAlign: "center",
                    }}
                  >
                    {WEEK_BARS.map((b) => (
                      <span key={b.day}>{b.day}</span>
                    ))}
                  </div>

                  {/* Tag comparison table */}
                  <div
                    style={{
                      marginTop: 22,
                      borderTop: "1px solid #f0f0f3",
                      paddingTop: 14,
                    }}
                  >
                    <div
                      style={{
                        display: "grid",
                        gridTemplateColumns: "1fr 68px 68px",
                        fontSize: 11.5,
                        color: "#71717a",
                        marginBottom: 10,
                      }}
                    >
                      <span>Tag</span>
                      <span style={{ textAlign: "right" }}>This week</span>
                      <span style={{ textAlign: "right" }}>Last week</span>
                    </div>

                    {TAG_ROWS.map((row) => (
                      <div
                        key={row.name}
                        style={{
                          display: "grid",
                          gridTemplateColumns: "1fr 68px 68px",
                          alignItems: "center",
                          padding: "6px 0",
                          fontSize: 13.5,
                        }}
                      >
                        <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
                          <div
                            style={{
                              width: 7,
                              height: 7,
                              borderRadius: "50%",
                              backgroundColor: row.color,
                            }}
                          />
                          <span style={{ fontWeight: 500 }}>{row.name}</span>
                        </div>
                        <span style={{ textAlign: "right", fontWeight: 500, fontVariantNumeric: "tabular-nums" }}>
                          {row.thisWeek}
                        </span>
                        <span style={{ textAlign: "right", color: "#71717a", fontVariantNumeric: "tabular-nums" }}>
                          {row.lastWeek}
                        </span>
                      </div>
                    ))}

                    <div
                      style={{
                        display: "grid",
                        gridTemplateColumns: "1fr 68px 68px",
                        borderTop: "1px solid #f0f0f3",
                        marginTop: 8,
                        paddingTop: 10,
                        fontSize: 13.5,
                        fontWeight: 700,
                      }}
                    >
                      <span>Total</span>
                      <span style={{ textAlign: "right" }}>4h 12m</span>
                      <span style={{ textAlign: "right" }}>3h 40m</span>
                    </div>
                  </div>

                  {/* Peak Focus Hours Section (revealed cleanly on scroll!) */}
                  <div
                    style={{
                      marginTop: 22,
                      borderTop: "1px solid #f0f0f3",
                      paddingTop: 16,
                    }}
                  >
                    <div style={{ fontSize: 17, fontWeight: 700, letterSpacing: -0.3 }}>
                      Peak focus hours
                    </div>
                    <div style={{ display: "flex", gap: 7, marginTop: 10 }}>
                      {["All tags", "Work", "Study"].map((chip, idx) => (
                        <span
                          key={chip}
                          style={{
                            padding: "5px 12px",
                            borderRadius: 999,
                            fontSize: 12,
                            fontWeight: 600,
                            backgroundColor: idx === 0 ? "#111114" : "#f2f2f5",
                            color: idx === 0 ? "#ffffff" : "#3f3f46",
                          }}
                        >
                          {chip}
                        </span>
                      ))}
                    </div>

                    {/* Peak insight pill + mini hourly bars */}
                    <div
                      style={{
                        marginTop: 14,
                        padding: "14px 14px 12px",
                        borderRadius: 18,
                        backgroundColor: "#f7f7fa",
                      }}
                    >
                      <div style={{ fontSize: 12, color: "#71717a" }}>
                        Busiest window
                      </div>
                      <div style={{ fontSize: 19, fontWeight: 700, letterSpacing: -0.4, marginTop: 2 }}>
                        10:00 AM – 12:00 PM
                      </div>

                      <div
                        style={{
                          marginTop: 14,
                          height: 64,
                          display: "grid",
                          gridTemplateColumns: "repeat(7, 1fr)",
                          alignItems: "end",
                          gap: 8,
                        }}
                      >
                        {PEAK_HOURS.map((h, idx) => {
                          const pGrow = appleSpring(frame, 232 + idx * 8, {
                            damping: 22,
                            stiffness: 150,
                          });
                          return (
                            <div
                              key={h.label}
                              style={{
                                height: "100%",
                                display: "flex",
                                flexDirection: "column",
                                alignItems: "center",
                                justifyContent: "flex-end",
                                gap: 5,
                              }}
                            >
                              <div
                                style={{
                                  width: "100%",
                                  height: `${Math.round(h.pct * 44 * pGrow)}px`,
                                  borderRadius: 5,
                                  background: h.peak
                                    ? "linear-gradient(180deg, #ff9914 0%, #ea580c 100%)"
                                    : "#d4d4d8",
                                }}
                              />
                              <span style={{ fontSize: 9.5, color: "#71717a" }}>
                                {h.label}
                              </span>
                            </div>
                          );
                        })}
                      </div>
                    </div>
                  </div>
                </div>
              </div>
            </div>
          </IPhoneFrame>
        </div>
      </div>
    </AbsoluteFill>
  );
};
