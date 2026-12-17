import React from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";
import { EditorialCopy } from "../components/EditorialCopy";
import {
  CheckIcon,
  MusicNoteIcon,
  SpeakerSlashIcon,
  XIcon,
} from "../components/FocusIcons";
import { IPhoneFrame } from "../components/IPhoneFrame";
import {
  appleSpring,
  easeInOutCubic,
  prog,
  sceneFade,
  SF_FONT,
} from "../motion";
import { ACTS, CLASSICAL_TRACKS, NATURE_TRACKS } from "../themeData";

const APPLE_MUSIC_PLAYLISTS = [
  {
    name: "Deep Focus",
    curator: "Apple Music",
    colors: ["#1e2d4a", "#0d1424"],
  },
  {
    name: "Pure Ambient",
    curator: "Apple Music",
    colors: ["#2d3b38", "#101a18"],
  },
  {
    name: "Late Night Piano",
    curator: "Your Library",
    colors: ["#4a3525", "#1c130d"],
  },
  {
    name: "Lo-Fi Study Beats",
    curator: "Your Library",
    colors: ["#3b2547", "#180f21"],
  },
];

/**
 * Act 4 (0:24 - 0:32 | 480 frames):
 * Authentic Solem Soundscape Sheet synced to REAL bundled Clair de Lune (0-228f)
 * and REAL bundled Light Rain (228-360f), then Apple Music playlists (360-480f).
 */
export const Act4Soundscapes: React.FC = () => {
  const frame = useCurrentFrame();
  const dur = ACTS.soundscapes.duration;

  // Tab switch milestones synced to compose_score.py:
  // 0-228f (24.0-27.8s): Classical (Clair de Lune plays!)
  // 228-360f (27.8-30.0s): Nature (Light Rain plays!)
  // 360-480f (30.0-32.0s): Apple Music
  const activeTab: "classical" | "nature" | "appleMusic" =
    frame < 228 ? "classical" : frame < 360 ? "nature" : "appleMusic";

  const sheetSlide = appleSpring(frame, 2, { damping: 24, stiffness: 135 });
  const tabFade =
    activeTab === "classical"
      ? 1
      : activeTab === "nature"
        ? appleSpring(frame, 228, { damping: 26, stiffness: 160 })
        : appleSpring(frame, 360, { damping: 26, stiffness: 160 });

  const nowPlaying =
    activeTab === "classical"
      ? {
          cover: "covers/cover-pianoClair.jpg",
          title: "Clair de Lune",
          subtitle: "Claude Debussy · Solo Piano",
          badge: "NOW PLAYING · BUILT-IN OFFLINE",
          accent: "#e8b878",
        }
      : activeTab === "nature"
        ? {
            cover: "covers/cover-lightRain.jpg",
            title: "Light Rain",
            subtitle: "Soft steady rainfall",
            badge: "NOW PLAYING · BUILT-IN OFFLINE",
            accent: "#7cc2e0",
          }
        : {
            cover: null,
            title: "Deep Focus",
            subtitle: "Apple Music · Syncs with timer",
            badge: "APPLE MUSIC INTEGRATION",
            accent: "#fb5c74",
          };

  const sceneAlpha = sceneFade(frame, dur, 18, 20);

  return (
    <AbsoluteFill
      style={{
        backgroundColor: "#0a0a0d",
        opacity: sceneAlpha,
        overflow: "hidden",
      }}
    >
      {/* Seamless full-bleed reactive ambient aura */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          background: `radial-gradient(circle 760px at 22% 85%, ${nowPlaying.accent}24 0%, transparent 66%)`,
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
        {/* Left: Copy + Live Reactive Audio Card */}
        <div style={{ width: 760, fontFamily: SF_FONT }}>
          <EditorialCopy
            eyebrow="15 Soundscapes & Apple Music"
            headline={"Curated sounds.\nOr your playlists."}
            body="15 offline classical piano and ambient nature tracks—all free. Or connect Apple Music to play your own focus playlists automatically."
            frame={frame}
            startFrame={4}
          />

          {/* Live Now-Playing Sensory Pill */}
          <div
            style={{
              marginTop: 42,
              maxWidth: 590,
              padding: "18px 22px",
              borderRadius: 24,
              backgroundColor: "rgba(255,255,255,0.08)",
              border: "1px solid rgba(255,255,255,0.16)",
              display: "flex",
              alignItems: "center",
              gap: 18,
              opacity: appleSpring(frame, 14, { damping: 24, stiffness: 130 }),
            }}
          >
            {nowPlaying.cover ? (
              <Img
                src={staticFile(nowPlaying.cover)}
                style={{
                  width: 68,
                  height: 68,
                  borderRadius: 14,
                  objectFit: "cover",
                  flexShrink: 0,
                  boxShadow: "0 8px 20px rgba(0,0,0,0.4)",
                }}
              />
            ) : (
              <div
                style={{
                  width: 68,
                  height: 68,
                  borderRadius: 14,
                  background: "linear-gradient(145deg, #fa233b 0%, #fb5c74 100%)",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  flexShrink: 0,
                  boxShadow: "0 8px 22px rgba(250,35,59,0.35)",
                }}
              >
                <MusicNoteIcon size={30} color="#ffffff" />
              </div>
            )}

            <div style={{ flex: 1, minWidth: 0 }}>
              <div
                style={{
                  fontSize: 12,
                  fontWeight: 600,
                  letterSpacing: "0.10em",
                  color: nowPlaying.accent,
                  marginBottom: 4,
                }}
              >
                {nowPlaying.badge}
              </div>
              <div
                style={{
                  fontSize: 23,
                  fontWeight: 600,
                  color: "#ffffff",
                  letterSpacing: -0.3,
                }}
              >
                {nowPlaying.title}
              </div>
              <div
                style={{
                  fontSize: 15,
                  color: "rgba(255,255,255,0.62)",
                  marginTop: 2,
                }}
              >
                {nowPlaying.subtitle}
              </div>
            </div>

            {/* Gentle deterministic waveform bars */}
            <div
              style={{
                display: "flex",
                alignItems: "center",
                gap: 4,
                height: 36,
                paddingRight: 6,
              }}
            >
              {[0, 1, 2, 3, 4].map((b) => {
                const t = frame / 60;
                const h =
                  10 +
                  22 *
                    (0.5 +
                      0.5 *
                        Math.sin(t * (3.6 + b * 0.9) + b * 1.4) *
                        Math.cos(t * 1.9 - b * 0.7));
                return (
                  <div
                    key={b}
                    style={{
                      width: 4,
                      height: h,
                      borderRadius: 99,
                      backgroundColor: nowPlaying.accent,
                      opacity: 0.9,
                    }}
                  />
                );
              })}
            </div>
          </div>
        </div>

        {/* Right: iPhone displaying authentic FocusSoundSheet */}
        <IPhoneFrame height={870} statusBarScheme="dark">
          {/* Underlying dark Tidal Dots background behind sheet */}
          <Img
            src={staticFile("themes/tidalDots.png")}
            style={{
              position: "absolute",
              inset: 0,
              width: "100%",
              height: "100%",
              objectFit: "cover",
              opacity: 0.65,
            }}
          />

          {/* Native iOS Sheet rising cleanly from bottom */}
          <div
            style={{
              position: "absolute",
              left: 0,
              right: 0,
              top: 56,
              bottom: 0,
              backgroundColor: "#ffffff",
              borderTopLeftRadius: 34,
              borderTopRightRadius: 34,
              display: "flex",
              flexDirection: "column",
              fontFamily: SF_FONT,
              color: "#111114",
              overflow: "hidden",
              transform: `translateY(${(1 - sheetSlide) * 180}px)`,
              boxShadow: "0 -12px 40px rgba(0,0,0,0.45)",
            }}
          >
            {/* Grab indicator */}
            <div
              style={{
                width: 36,
                height: 4.5,
                borderRadius: 99,
                backgroundColor: "rgba(0,0,0,0.18)",
                margin: "9px auto 4px",
              }}
            />

            {/* Nav header */}
            <div
              style={{
                display: "flex",
                alignItems: "center",
                justifyContent: "space-between",
                padding: "4px 18px 12px",
              }}
            >
              <div
                style={{
                  width: 34,
                  height: 34,
                  borderRadius: "50%",
                  backgroundColor: "#f2f2f5",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                }}
              >
                <XIcon size={16} color="#111114" />
              </div>
              <span style={{ fontSize: 17, fontWeight: 600, letterSpacing: -0.2 }}>
                Soundscape
              </span>
              <div style={{ width: 34 }} />
            </div>

            {/* Category pills: Classical · Nature · Apple Music */}
            <div
              style={{
                display: "flex",
                gap: 8,
                padding: "0 18px 14px",
              }}
            >
              {(
                [
                  { id: "classical", label: "Classical" },
                  { id: "nature", label: "Nature" },
                  { id: "appleMusic", label: "Apple Music" },
                ] as const
              ).map((tab) => {
                const selected = activeTab === tab.id;
                return (
                  <div
                    key={tab.id}
                    style={{
                      padding: "8px 15px",
                      borderRadius: 999,
                      fontSize: 13.5,
                      fontWeight: 500,
                      backgroundColor: selected ? "#111114" : "#f2f2f5",
                      color: selected ? "#ffffff" : "#111114",
                    }}
                  >
                    {tab.label}
                  </div>
                );
              })}
            </div>

            {/* Sheet Content Grid */}
            <div
              style={{
                flex: 1,
                padding: "2px 18px 14px",
                overflow: "hidden",
                opacity: tabFade,
                transform: `translateY(${(1 - tabFade) * 14}px)`,
              }}
            >
              {activeTab === "appleMusic" ? (
                <div style={{ display: "flex", flexDirection: "column", gap: 14 }}>
                  <div
                    style={{
                      display: "flex",
                      alignItems: "center",
                      justifyContent: "space-between",
                    }}
                  >
                    <span style={{ fontSize: 16, fontWeight: 600, letterSpacing: -0.2 }}>
                      Curated for Focus
                    </span>
                    <span
                      style={{
                        fontSize: 11.5,
                        fontWeight: 600,
                        color: "#e62c4a",
                        backgroundColor: "rgba(250,35,59,0.10)",
                        padding: "3px 9px",
                        borderRadius: 999,
                      }}
                    >
                      Connected
                    </span>
                  </div>

                  <div
                    style={{
                      display: "grid",
                      gridTemplateColumns: "1fr 1fr",
                      gap: 12,
                    }}
                  >
                    {APPLE_MUSIC_PLAYLISTS.map((pl, idx) => {
                      const isSel = idx === 0;
                      return (
                        <div key={pl.name}>
                          <div
                            style={{
                              position: "relative",
                              aspectRatio: "1 / 1",
                              borderRadius: 15,
                              background: `linear-gradient(145deg, ${pl.colors[0]} 0%, ${pl.colors[1]} 100%)`,
                              display: "flex",
                              alignItems: "center",
                              justifyContent: "center",
                              boxShadow: isSel
                                ? "0 0 0 2.5px #ffffff, 0 0 0 4.5px #111114"
                                : "none",
                            }}
                          >
                            <MusicNoteIcon size={34} color="rgba(255,255,255,0.75)" />
                            {isSel && (
                              <div
                                style={{
                                  position: "absolute",
                                  top: 8,
                                  right: 8,
                                  width: 22,
                                  height: 22,
                                  borderRadius: "50%",
                                  backgroundColor: "#ffffff",
                                  display: "flex",
                                  alignItems: "center",
                                  justifyContent: "center",
                                }}
                              >
                                <CheckIcon size={13} color="#111114" strokeWidth={3} />
                              </div>
                            )}
                          </div>
                          <div style={{ fontSize: 13.5, fontWeight: 600, marginTop: 7 }}>
                            {pl.name}
                          </div>
                          <div style={{ fontSize: 11.5, color: "#71717a", marginTop: 1 }}>
                            {pl.curator}
                          </div>
                        </div>
                      );
                    })}
                  </div>
                </div>
              ) : (
                <div
                  style={{
                    display: "grid",
                    gridTemplateColumns: "1fr 1fr",
                    gap: "12px 12px",
                  }}
                >
                  {(activeTab === "classical" ? CLASSICAL_TRACKS : NATURE_TRACKS).map(
                    (track) => {
                      const isSelected =
                        (activeTab === "classical" && track.id === "pianoClair") ||
                        (activeTab === "nature" && track.id === "lightRain");
                      return (
                        <div key={track.id}>
                          <div
                            style={{
                              position: "relative",
                              aspectRatio: "4 / 3",
                              borderRadius: 14,
                              overflow: "hidden",
                              boxShadow: isSelected
                                ? "0 0 0 2.5px #ffffff, 0 0 0 4.5px #111114"
                                : "none",
                            }}
                          >
                            <Img
                              src={staticFile(track.cover)}
                              style={{
                                width: "100%",
                                height: "100%",
                                objectFit: "cover",
                              }}
                            />
                            {isSelected && (
                              <div
                                style={{
                                  position: "absolute",
                                  top: 7,
                                  right: 7,
                                  width: 21,
                                  height: 21,
                                  borderRadius: "50%",
                                  backgroundColor: "#ffffff",
                                  display: "flex",
                                  alignItems: "center",
                                  justifyContent: "center",
                                  boxShadow: "0 2px 8px rgba(0,0,0,0.35)",
                                }}
                              >
                                <CheckIcon size={12} color="#111114" strokeWidth={3} />
                              </div>
                            )}
                          </div>
                          <div
                            style={{
                              fontSize: 13.5,
                              fontWeight: isSelected ? 600 : 500,
                              marginTop: 6,
                              letterSpacing: -0.2,
                              whiteSpace: "nowrap",
                              overflow: "hidden",
                              textOverflow: "ellipsis",
                            }}
                          >
                            {track.title}
                          </div>
                          <div
                            style={{
                              fontSize: 11,
                              color: "#71717a",
                              marginTop: 1,
                              whiteSpace: "nowrap",
                              overflow: "hidden",
                              textOverflow: "ellipsis",
                            }}
                          >
                            {track.subtitle}
                          </div>
                        </div>
                      );
                    },
                  )}
                </div>
              )}
            </div>

            {/* Bottom Volume Slider + Silent bar */}
            <div
              style={{
                borderTop: "1px solid rgba(0,0,0,0.08)",
                padding: "10px 18px 26px",
                backgroundColor: "#ffffff",
                display: "flex",
                flexDirection: "column",
                gap: 10,
              }}
            >
              {/* Volume bar */}
              <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
                <div style={{ width: 6, height: 6, borderRadius: 99, backgroundColor: "#a1a1aa" }} />
                <div
                  style={{
                    flex: 1,
                    height: 4,
                    borderRadius: 99,
                    backgroundColor: "#e4e4e7",
                    position: "relative",
                  }}
                >
                  <div
                    style={{
                      width: `${68 + 8 * easeInOutCubic(prog(frame, 180, 260))}%`,
                      height: "100%",
                      borderRadius: 99,
                      backgroundColor: "#111114",
                    }}
                  />
                  <div
                    style={{
                      position: "absolute",
                      top: -7,
                      left: `${68 + 8 * easeInOutCubic(prog(frame, 180, 260))}%`,
                      transform: "translateX(-50%)",
                      width: 18,
                      height: 18,
                      borderRadius: "50%",
                      backgroundColor: "#ffffff",
                      boxShadow: "0 2px 6px rgba(0,0,0,0.22)",
                    }}
                  />
                </div>
                <div style={{ width: 10, height: 10, borderRadius: 99, backgroundColor: "#52525b" }} />
              </div>

              {/* Silent button */}
              <div
                style={{
                  height: 38,
                  borderRadius: 999,
                  backgroundColor: "#f2f2f5",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  gap: 6,
                  fontSize: 13.5,
                  fontWeight: 500,
                }}
              >
                <SpeakerSlashIcon size={14} color="#111114" />
                <span>Silent</span>
              </div>
            </div>
          </div>
        </IPhoneFrame>
      </div>
    </AbsoluteFill>
  );
};
