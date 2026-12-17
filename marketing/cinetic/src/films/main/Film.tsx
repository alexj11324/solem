import React from 'react';
import { AbsoluteFill, Audio, Img, Sequence, staticFile, useCurrentFrame } from 'remotion';
import {
  at,
  Camera,
  ChipBloom,
  creep,
  Cues,
  db,
  DepthField,
  DiveInto,
  ease,
  FloorTilt,
  GradientPass,
  Ground,
  InkLine,
  interpolate,
  LightSweep,
  live,
  lookLight,
  mix,
  NoticePile,
  PullTilt,
  Push,
  PushApart,
  RiseLine,
  ScaleJump,
  settle,
  Shove,
  softShadow,
  TiltLift,
  VelocityCut,
  WhipGate,
  type Cue,
} from '../../kit';
import { sfx } from '../../sfx';
import { COPY, CURATED_THEMES, fontOf, type Locale } from './copy';
import { AppStoreBadge } from './ui/AppStoreBadge';
import { LiveActivityRowTrack } from './ui/LiveActivityStage';
import { SimPhone } from './ui/SimPhone';
import { LiveThemeBackdrop } from './ui/SolemTimerFace';

// ---------------------------------------------------------------------------
// Timeline (1800 frames @ 30 fps = 60.0 s) — pure #FFFFFF world, 0 glows
// True cinetic rhythm: punchy full-frame kinetic type alternating with 3D-camera
// real native iOS Simulator recordings (ZERO PPT split-screen slides!)
// ---------------------------------------------------------------------------
export const T = {
  open: 0,
  push: 146,
  scale: 195,
  turn: 240,
  chip: 356,
  swipe: 426,
  wall: 564,
  ruler: 670,
  soundType: 846,
  sound: 892,
  flow: 1136,
  live: 1248,
  statsType: 1348,
  stats: 1386,
  awards: 1536,
  share: 1664,
  claim: 1720,
  lockup: 1746,
  end: 1800,
} as const;

export const LOCKUP = T.lockup;
export const duration = T.end;

export const JOINS: ({ at: number; len: number } | number)[] = [
  { at: 146, len: 16 },  // Pile -> PushApart
  { at: 195, len: 14 },  // PushApart -> Giant 25:00 ScaleJump
  { at: 240, len: 14 },  // Breath gap -> PullTilt into real Amber Sun (+8 dB!)
  { at: 344, len: 22 },  // WhipGate -> ChipBloom ("14 living [chip] themes")
  { at: 410, len: 18 },  // ChipBloom -> 3D Camera real native swipe
  { at: 558, len: 12 },  // VelocityCut -> FloorTilt 14-theme 3D wall
  { at: 652, len: 18 },  // DiveInto Solar Horizon -> Macro real native ruler
  { at: 840, len: 12 },  // VelocityCut -> Full-frame Soundscapes type punch
  { at: 892, len: 20 },  // TiltLift -> Real native FocusSoundSheet
  { at: 1122, len: 22 }, // WhipGate -> Real native Nocturne Grain deep flow
  { at: 1234, len: 14 }, // Push -> RowTrack Live Activity & Widgets
  { at: 1348, len: 12 }, // Beat cut -> Full-frame Stats type punch
  { at: 1386, len: 20 }, // TiltLift -> Real native scrolling Stats + Peak Hours
  { at: 1522, len: 16 }, // Shove -> DepthField real Achievements + 360° 3D Medal
  { at: 1650, len: 14 }, // Push -> Real native FocusShareView
  { at: 1712, len: 14 }, // Share -> GradientPass closing claim & App Store lockup
];

// Exact 7x2 14-theme wall tile geometry (index 8 = Solar Horizon, row 1 col 1)
const WALL_LEFT = 186;
const WALL_TOP = 188;
const WALL_TILE_W = 204;
const WALL_TILE_H = 342;
const WALL_GAP_X = 20;
const WALL_GAP_Y = 22;
const SOLAR_BOX = {
  x: WALL_LEFT + 1 * (WALL_TILE_W + WALL_GAP_X) + WALL_TILE_W / 2,
  y: WALL_TOP + 1 * (WALL_TILE_H + WALL_GAP_Y) + WALL_TILE_H / 2,
  w: WALL_TILE_W,
  h: WALL_TILE_H,
  r: 24,
};

const INK = '#111318';

// ---------------------------------------------------------------------------
// Beat 1 (0..146): Escalating Notification Pile on #FFFFFF
// ---------------------------------------------------------------------------
const Beat1Open: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const c = COPY[locale];
  const look = { ...lookLight('#E88B2E', '#FFFFFF'), font: fontOf(locale) };
  const drift = live(frame, { drift: 4, push: 0.008, roll: 0.06, start: 0, seed: 1 });

  return (
    <AbsoluteFill style={{ background: '#FFFFFF', transform: drift.transform }}>
      <NoticePile
        L={look}
        items={c.notices}
        at={-10}
        times={[0, 34, 56, 72, 86, 98]}
        collapseAt={128}
        x={960}
        y={260}
        w={830}
        size={30}
        stack="lines"
      />
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------------------
// Beat 2 (146..195): PushApart — Solem Amber Sun orb prises the headline apart
// ---------------------------------------------------------------------------
const Beat2PushApart: React.FC<{ locale: Locale }> = ({ locale }) => {
  const c = COPY[locale];
  const ff = fontOf(locale);

  return (
    <AbsoluteFill style={{ background: '#FFFFFF' }}>
      <PushApart
        left={c.pushLeft}
        right={c.pushRight}
        from={T.push}
        at={T.push + 10}
        dur={16}
        objSize={360}
        size={locale === 'zh' ? 132 : 142}
        weight={540}
        color={INK}
        font={ff}
        node={
          <Img
            src={staticFile('orbs/AmberSunOrb.png')}
            style={{
              width: 360,
              height: 360,
              borderRadius: 360,
              objectFit: 'cover',
              boxShadow: softShadow(6, '#FFFFFF'),
            }}
          />
        }
      />
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------------------
// Beat 3 (195..240): Spectacle 25:00 ScaleJump + Breath Gap into +8 dB Downbeat
// ---------------------------------------------------------------------------
const Beat3Scale: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const ff = fontOf(locale);
  const drift = live(frame, { drift: 5, push: 0.025, roll: 0.08, start: T.scale, seed: 3 });
  const prePush = 1 + 0.08 * at(frame, T.scale + 12, 33, ease.in);

  return (
    <AbsoluteFill style={{ background: '#FFFFFF', transform: `${drift.transform} scale(${prePush})` }}>
      <ScaleJump
        text="25:00"
        at={T.scale}
        big={3.25}
        mid={1.65}
        hold={10}
        midFor={3}
        size={176}
        weight={580}
        color={INK}
        font={ff}
        idle={true}
      />
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------------------
// Beat 4 (240..356): PullTilt — 2.4x close on REAL native Liquid Glass 25:00,
// swinging back into dramatic 3D perspective on pure #FFFFFF!
// ---------------------------------------------------------------------------
const Beat4HeroOrbit: React.FC<{ locale: Locale }> = ({ locale }) => (
  <AbsoluteFill style={{ background: '#FFFFFF' }}>
    <PullTilt
      at={T.turn}
      dur={14}
      from={2.4}
      fx={960}
      fy={516}
      turn={-18}
      tilt={9}
      roll={-2.5}
      drift={104}
    >
      <AbsoluteFill style={{ alignItems: 'center', justifyContent: 'center' }}>
        <SimPhone
          locale={locale}
          scene="amber-hero"
          from={T.turn}
          offset={6}
          scale={0.98}
        />
      </AbsoluteFill>
    </PullTilt>
  </AbsoluteFill>
);

// ---------------------------------------------------------------------------
// Beat 6 (426..564): 3D Orbiting Camera on REAL Native 1:1 Theme Swipes
// ---------------------------------------------------------------------------
const Beat6Swipe: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  // Pull cleanly out of ChipBloom's full-bleed Amber Sun (426..440) into 3D orbiting iPhone
  const keys = [
    { f: T.swipe, x: 0, y: 0, zoom: 3.15, rx: 0, ry: 0, rz: 0 },
    { f: T.swipe + 16, x: 0, y: 0, zoom: 1.04, rx: 5, ry: 14, rz: -1.5, curve: ease.out },
    { f: T.swipe + 76, x: 0, y: 0, zoom: 1.08, rx: 2, ry: -2, rz: 0.5, curve: ease.glide },
    { f: T.wall, x: 0, y: 0, zoom: 1.06, rx: 6, ry: -16, rz: 1.8, curve: ease.glide },
  ];
  const drift = live(frame, { drift: 4, push: 0.005, roll: 0.06, start: T.swipe + 16, seed: 6 });

  return (
    <AbsoluteFill style={{ background: '#FFFFFF' }}>
      <Camera keys={keys} perspective={2000}>
        <AbsoluteFill style={{ alignItems: 'center', justifyContent: 'center', transform: drift.transform }}>
          <SimPhone
            locale={locale}
            scene="home-swipe"
            from={T.swipe}
            offset={14} // strict 1.0x: smooth Amber Sun -> Tidal Dots -> Nocturne Grain -> Curl Ink!
            scale={0.98}
          />
        </AbsoluteFill>
      </Camera>
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------------------
// Beat 5 -> Beat 6: ChipBloom ("14 living [Amber Sun] themes") -> Real Swipe
// ---------------------------------------------------------------------------
const Beat5And6: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const c = COPY[locale];
  const ff = fontOf(locale);
  const drift = live(frame, { drift: 3, push: 0.008, roll: 0.04, start: T.chip, seed: 5 });

  if (frame >= T.swipe) return <Beat6Swipe locale={locale} />;

  return (
    <AbsoluteFill style={{ background: '#FFFFFF', transform: drift.transform }}>
      <ChipBloom
        at={T.swipe - 16}
        dur={6}
        open={10}
        before={c.chipBefore}
        after={c.chipAfter}
        style={{
          fontFamily: ff,
          fontWeight: 540,
          fontSize: locale === 'zh' ? 116 : 124,
          letterSpacing: '-0.025em',
          color: INK,
        }}
        chip={{ w: 236, h: 134, r: 28 }}
        shadow={softShadow(4, '#FFFFFF')}
        from={<AbsoluteFill style={{ background: '#FFFFFF' }} />}
        to={
          <AbsoluteFill>
            <LiveThemeBackdrop themeId="amberSun" useVideo={true} startFrom={6} />
          </AbsoluteFill>
        }
      />
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------------------
// Beat 7 (564..670): 3D FloorTilt 14-Theme Pure-Metal Gallery -> DiveInto Solar Horizon
// ---------------------------------------------------------------------------
const HERO_LIVE_IDS = new Set(['amberSun', 'nocturneGrain', 'solarHorizon', 'auroraSilk']);

const Beat7FloorWall: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const c = COPY[locale];
  const ff = fontOf(locale);
  const drift = live(frame, { drift: 3, push: 0.008, roll: 0.04, start: T.wall + 18, seed: 7 });

  return (
    <FloorTilt
      at={T.wall}
      dur={22}
      from={{ tilt: 38, turn: -16, zoom: 0.9, y: 70 }}
      to={{ tilt: 0, turn: 0, zoom: 1.0, y: 0 }}
      ground="#FFFFFF"
      perspective={2000}
    >
      <AbsoluteFill style={{ background: '#FFFFFF', fontFamily: ff, transform: drift.transform }}>
        {CURATED_THEMES.map((theme, idx) => {
          const row = Math.floor(idx / 7);
          const col = idx % 7;
          const x = WALL_LEFT + col * (WALL_TILE_W + WALL_GAP_X);
          const y = WALL_TOP + row * (WALL_TILE_H + WALL_GAP_Y);
          const isSolar = theme.id === 'solarHorizon';
          const tileBody = (
            <div
              style={{
                width: WALL_TILE_W,
                height: WALL_TILE_H,
                borderRadius: 24,
                overflow: 'hidden',
                position: 'relative',
                boxShadow: softShadow(3, '#FFFFFF'),
                border: isSolar ? '2.5px solid #F59E0B' : '1px solid rgba(17,19,24,0.08)',
              }}
            >
              <LiveThemeBackdrop
                themeId={theme.id}
                useVideo={frame < T.ruler - 18 && HERO_LIVE_IDS.has(theme.id)}
                startFrom={idx * 5}
              />
              <div
                style={{
                  position: 'absolute',
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 86,
                  background: theme.light
                    ? 'linear-gradient(180deg, transparent 0%, rgba(255,255,255,0.84) 100%)'
                    : 'linear-gradient(180deg, transparent 0%, rgba(10,12,18,0.84) 100%)',
                }}
              />
              {theme.free && (
                <div
                  style={{
                    position: 'absolute',
                    top: 12,
                    right: 12,
                    padding: '4px 11px',
                    borderRadius: 99,
                    background: theme.light ? 'rgba(17,19,24,0.84)' : 'rgba(255,255,255,0.92)',
                    color: theme.light ? '#FFFFFF' : '#111318',
                    fontSize: 13.5,
                    fontWeight: 640,
                  }}
                >
                  {c.freeLabel}
                </div>
              )}
              <div
                style={{
                  position: 'absolute',
                  left: 14,
                  right: 14,
                  bottom: 14,
                  fontSize: 17,
                  fontWeight: 600,
                  letterSpacing: '-0.015em',
                  color: theme.light ? '#111318' : '#FFFFFF',
                  whiteSpace: 'nowrap',
                  overflow: 'hidden',
                  textOverflow: 'ellipsis',
                }}
              >
                {locale === 'zh' ? theme.zh : theme.en}
              </div>
            </div>
          );
          return (
            <div key={theme.id} style={{ position: 'absolute', left: x, top: y }}>
              {isSolar ? (
                <LightSweep at={T.wall + 58} dur={16} w={WALL_TILE_W} h={WALL_TILE_H} radius={24} strength={0.85}>
                  {tileBody}
                </LightSweep>
              ) : (
                tileBody
              )}
            </div>
          );
        })}
      </AbsoluteFill>
    </FloorTilt>
  );
};

// ---------------------------------------------------------------------------
// Beat 8 (670..846): Continuous 3D Macro Camera on REAL Native Ruler -> Tags & Auto-Repeat
// ---------------------------------------------------------------------------
const Beat8RulerAndTags: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  // Zoomed 1.5x right onto the real native tactile ruler (670..780), then pulls cleanly back & up to show Work tag + Auto-Repeat (780..846)!
  const keys = [
    { f: T.ruler, x: 0, y: 34, zoom: 1.48, rx: 4, ry: -8, rz: -1 },
    { f: T.ruler + 110, x: 0, y: 26, zoom: 1.54, rx: 2, ry: 4, rz: 0.6, curve: ease.glide },
    { f: T.ruler + 132, x: 0, y: -24, zoom: 1.04, rx: 6, ry: -10, rz: -1, curve: ease.inOut },
    { f: T.soundType, x: 0, y: -32, zoom: 1.08, rx: 4, ry: -14, rz: -1.4, curve: ease.out },
  ];
  const drift = live(frame, { drift: 3, push: 0.004, roll: 0.05, start: T.ruler, seed: 8 });

  return (
    <AbsoluteFill style={{ background: '#FFFFFF' }}>
      <Camera keys={keys} perspective={2100}>
        <AbsoluteFill style={{ alignItems: 'center', justifyContent: 'center', transform: drift.transform }}>
          <SimPhone
            locale={locale}
            scene="ruler-tags"
            from={T.ruler - 18}
            offset={0} // strict 1.0x VSync CADisplayLink: 25->45->∞->25->Work->Auto-Repeat frame-for-frame!
            scale={0.98}
          />
        </AbsoluteFill>
      </Camera>
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------------------
// Beat 9 (846..892): Full-Frame Kinetic Type Punch — Soundscapes (2 clean lines)
// ---------------------------------------------------------------------------
const Beat9SoundType: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const c = COPY[locale];
  const ff = fontOf(locale);
  const drift = live(frame, { drift: 4, push: 0.015, roll: 0.04, start: T.soundType, seed: 9 });
  const fontSize = locale === 'zh' ? 104 : 112;

  return (
    <AbsoluteFill style={{ background: '#FFFFFF', transform: drift.transform }}>
      <RiseLine
        text={c.soundPunchLine1}
        at={T.soundType + 2}
        gap={3}
        dur={13}
        maxWidth={1500}
        size={fontSize}
        weight={560}
        color={INK}
        font={ff}
        x={960}
        y={476}
      />
      <RiseLine
        text={c.soundPunchLine2}
        at={T.soundType + 8}
        gap={3}
        dur={13}
        maxWidth={1500}
        size={locale === 'zh' ? 88 : 96}
        weight={500}
        color="#525866"
        font={ff}
        x={960}
        y={604}
      />
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------------------
// Beat 10 (892..1136): Real Native FocusSoundSheet in 3D Camera + REAL Debussy & Rain Audio!
// ---------------------------------------------------------------------------
const Beat10Soundscapes: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  // Smooth continuous 3D orbit & zoom-in while viewer hears real Clair de Lune -> Light Rain -> Apple Music
  const keys = [
    { f: T.sound, x: 0, y: 12, zoom: 1.04, rx: 4, ry: -10, rz: -1 },
    { f: T.sound + 115, x: 0, y: 4, zoom: 1.15, rx: 1, ry: 2, rz: 0.3, curve: ease.glide },
    { f: T.flow, x: 0, y: 0, zoom: 1.08, rx: 5, ry: 12, rz: 1.2, curve: ease.glide },
  ];
  const drift = live(frame, { drift: 4, push: 0.006, roll: 0.06, start: T.sound, seed: 10 });

  return (
    <AbsoluteFill>
      <Camera keys={keys} perspective={2100}>
        <AbsoluteFill style={{ alignItems: 'center', justifyContent: 'center', transform: drift.transform }}>
          <SimPhone
            locale={locale}
            scene="soundscapes"
            from={T.sound}
            offset={locale === 'en' ? 0 : 48} // strict 1.0x: aligned Classical -> Nature (+75f) -> Apple Music (+155f)!
            scale={0.98}
          />
        </AbsoluteFill>
      </Camera>
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------------------
// Beat 11 (1136..1248): Real Native Nocturne Grain Deep Flow (Chrome Dissolves!)
// ---------------------------------------------------------------------------
const Beat11DeepFlow: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const keys = [
    { f: T.flow, x: 0, y: 0, zoom: 1.0, rx: 6, ry: 8, rz: 0.8 },
    { f: T.flow + 30, x: 0, y: 0, zoom: 1.06, rx: 0, ry: 0, rz: 0, curve: ease.out },
    { f: T.live, x: 0, y: 0, zoom: 1.24, rx: 0, ry: 0, rz: 0, curve: ease.glide },
  ];

  return (
    <AbsoluteFill style={{ background: '#FFFFFF' }}>
      <Camera keys={keys} perspective={2200}>
        <AbsoluteFill style={{ alignItems: 'center', justifyContent: 'center' }}>
          <SimPhone
            locale={locale}
            scene="deep-flow"
            from={T.flow - 14}
            offset={14} // strict 1.0x: brief idle Nocturne Grain -> Play tap -> chrome vanishes -> 40 ticks pulse!
            scale={0.98}
          />
        </AbsoluteFill>
      </Camera>
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------------------
// Beat 13 (1348..1386): Full-Frame Kinetic Type Punch — Stats & Peak Hours
// ---------------------------------------------------------------------------
const Beat13StatsType: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const c = COPY[locale];
  const ff = fontOf(locale);
  const drift = live(frame, { drift: 4, push: 0.015, roll: 0.04, start: T.statsType, seed: 13 });

  return (
    <AbsoluteFill style={{ background: '#FFFFFF', transform: drift.transform }}>
      <InkLine
        text={c.statsPunchLine}
        at={T.statsType + 2}
        gap={5}
        size={locale === 'zh' ? 112 : 118}
        weight={540}
        color={INK}
        tint="#C8CCD4"
        fit={0.82}
        x={960}
        y={540}
        font={ff}
      />
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------------------
// Beat 14 (1386..1536): Real Native Scrolling Pro StatsView + Peak Hours + Sync Chips
// ---------------------------------------------------------------------------
const Beat14Stats: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const c = COPY[locale];
  const ff = fontOf(locale);
  const keys = [
    { f: T.stats, x: 0, y: 0, zoom: 1.02, rx: 4, ry: 10, rz: 0.8 },
    { f: T.stats + 72, x: -110, y: 0, zoom: 1.08, rx: 2, ry: -6, rz: -0.6, curve: ease.glide },
    { f: T.awards, x: -130, y: 0, zoom: 1.04, rx: 4, ry: -12, rz: -1, curve: ease.glide },
  ];
  const pChip1 = at(frame, T.stats + 56, 16, ease.out);
  const pChip2 = at(frame, T.stats + 70, 16, ease.out);

  return (
    <AbsoluteFill style={{ fontFamily: ff }}>
      <Camera keys={keys} perspective={2100}>
        <AbsoluteFill style={{ alignItems: 'center', justifyContent: 'center' }}>
          <SimPhone
            locale={locale}
            scene="stats"
            from={T.stats}
            offset={14} // 0.47s: holds Focus Trend -> scrolls smoothly into Time by Tag & Peak Hours!
            scale={0.98}
          />
        </AbsoluteFill>
      </Camera>

      {/* Two clean floating native integration chips appearing as Stats scrolls to Peak Hours */}
      <div
        style={{
          position: 'absolute',
          right: 164,
          top: 396,
          width: 490,
          display: 'flex',
          flexDirection: 'column',
          gap: 22,
        }}
      >
        <div
          style={{
            background: '#FFFFFF',
            borderRadius: 30,
            border: '1.5px solid rgba(17,19,24,0.08)',
            boxShadow: softShadow(4, '#FFFFFF'),
            padding: '22px 26px',
            display: 'flex',
            alignItems: 'center',
            gap: 18,
            transform: `translateX(${mix(pChip1, 64, 0)}px)`,
            opacity: pChip1,
          }}
        >
          <div style={{ width: 58, height: 58, borderRadius: 16, background: '#EFF6FF', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
            <svg width="32" height="32" viewBox="0 0 24 24" fill="none" stroke="#2563EB" strokeWidth="2.1" strokeLinecap="round" strokeLinejoin="round">
              <path d="M17.5 19H9a7 7 0 1 1 6.71-9h1.79a4.5 4.5 0 1 1 0 9Z" />
            </svg>
          </div>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 3 }}>
            <span style={{ fontSize: 23, fontWeight: 620, color: INK }}>{c.icloudTitle}</span>
            <span style={{ fontSize: 16.5, fontWeight: 480, color: '#6B7280' }}>{c.icloudSub}</span>
          </div>
        </div>

        <div
          style={{
            background: '#FFFFFF',
            borderRadius: 30,
            border: '1.5px solid rgba(17,19,24,0.08)',
            boxShadow: softShadow(4, '#FFFFFF'),
            padding: '22px 26px',
            display: 'flex',
            alignItems: 'center',
            gap: 18,
            transform: `translateX(${mix(pChip2, 64, 0)}px)`,
            opacity: pChip2,
          }}
        >
          <Img
            src={staticFile('brand/AppleHealth.png')}
            style={{ width: 58, height: 58, borderRadius: 15, objectFit: 'cover', flexShrink: 0, boxShadow: '0 4px 12px rgba(17,19,24,0.1)' }}
          />
          <div style={{ display: 'flex', flexDirection: 'column', gap: 3 }}>
            <span style={{ fontSize: 23, fontWeight: 620, color: INK }}>{c.healthTitle}</span>
            <span style={{ fontSize: 16.5, fontWeight: 480, color: '#6B7280' }}>{c.healthSub}</span>
          </div>
        </div>
      </div>
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------------------
// Beat 15 (1536..1664): DepthField — Real Achievements -> Live 360° Spinning 3D Medal!
// ---------------------------------------------------------------------------
const Beat15Achievements: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const zoomIn = 1 + 0.12 * at(frame, T.awards + 52, 68, ease.out);
  const medalNode = (src: string, size: number) => (
    <Img
      src={staticFile(src)}
      style={{
        width: size,
        height: size,
        objectFit: 'contain',
        filter: 'drop-shadow(0 18px 26px rgba(17,19,24,0.18))',
      }}
    />
  );

  return (
    <AbsoluteFill style={{ background: '#FFFFFF' }}>
      <DepthField
        at={T.awards}
        dur={20}
        near={0.72}
        drift={0.7}
        blur={5}
        items={[
          // Parallax 3D sculpted medals framed cleanly inside title-safe area, never colliding with iPhone bezel
          { x: 0.16, y: 0.26, depth: 1.08, node: medalNode('awards/FirstAward.png', 184) },
          { x: 0.84, y: 0.25, depth: 1.1, node: medalNode('awards/TenAward.png', 190) },
          { x: 0.18, y: 0.76, depth: 1.18, node: medalNode('awards/HourTwentyFive.png', 180) },
          { x: 0.82, y: 0.76, depth: 1.16, node: medalNode('awards/StreakSeven.png', 186) },
          { x: 0.26, y: 0.50, depth: 1.48, node: medalNode('awards/HourFive.png', 150) },
          { x: 0.74, y: 0.51, depth: 1.46, node: medalNode('awards/StreakThirty.png', 152) },
          // Focal center subject: REAL native AchievementsView -> live 360° AwardDetailView!
          {
            x: 0.5,
            y: 0.5,
            depth: 1,
            fixed: true,
            node: (
              <div style={{ transform: `scale(${zoomIn})` }}>
                <SimPhone
                  locale={locale}
                  scene="achievements"
                  from={T.awards - 14}
                  offset={14} // strict 1.0x VSync TimelineView: Achievements -> full 360° 3D Christmas 2026 spin!
                  scale={0.96}
                />
              </div>
            ),
          },
        ]}
      />
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------------------
// Beat 16 (1664..1720): Real Native FocusShareView (@3x Milestone Share Card)
// ---------------------------------------------------------------------------
const Beat16Share: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const exitP = at(frame, T.claim - 10, 10, ease.in);
  const keys = [
    { f: T.share, x: 0, y: 0, zoom: 1.04, rx: 5, ry: -12, rz: -1.2 },
    { f: T.claim, x: 0, y: 0, zoom: 1.1, rx: 1, ry: 4, rz: 0.4, curve: ease.glide },
  ];

  return (
    <AbsoluteFill style={{ background: '#FFFFFF', transform: `translateY(${exitP * 1120}px)` }}>
      <Camera keys={keys} perspective={2100}>
        <AbsoluteFill style={{ alignItems: 'center', justifyContent: 'center' }}>
          <SimPhone
            locale={locale}
            scene="share"
            from={T.share - 14}
            offset={0}
            scale={0.98}
          />
        </AbsoluteFill>
      </Camera>
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------------------
// Beat 17 (1720..1800): Closing Claim (GradientPass) -> Solem Icon + App Store
// Strictly pure #FFFFFF ground, ZERO glow, ZERO SFX (pure music fade out)
// ---------------------------------------------------------------------------
const Beat17Lockup: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  const c = COPY[locale];
  const ff = fontOf(locale);

  const liftP = settle(frame, T.lockup - 16, 4.5);
  const lockP = at(frame, T.lockup, 16, ease.out);
  const badgeP = at(frame, T.lockup + 6, 16, ease.out);
  const finalCreep = 1 + 0.018 * creep(frame, T.lockup, 34);

  return (
    <AbsoluteFill style={{ background: '#FFFFFF', fontFamily: ff }}>
      <AbsoluteFill style={{ transform: `scale(${finalCreep})` }}>
        <GradientPass
          text={c.beat14Claim}
          at={T.claim}
          speed={locale === 'zh' ? 1.05 : 2.0}
          inkAfter={9}
          inkSpeed={locale === 'zh' ? 0.9 : 1.5}
          stops={['#F59E0B', '#D97706', '#9A3412']}
          size={locale === 'zh' ? 84 : 88}
          weight={540}
          color={INK}
          x={960}
          y={mix(liftP, 500, 232)}
          font={ff}
        />

        {frame >= T.lockup && (
          <div
            style={{
              position: 'absolute',
              left: 0,
              right: 0,
              top: 388,
              display: 'flex',
              flexDirection: 'column',
              alignItems: 'center',
              gap: 36,
            }}
          >
            <div
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: 34,
                transform: `translateY(${mix(lockP, 26, 0)}px) scale(${mix(lockP, 0.94, 1)})`,
                opacity: lockP,
              }}
            >
              <Img
                src={staticFile('brand/AppIcon.png')}
                style={{
                  width: 162,
                  height: 162,
                  borderRadius: 36,
                  boxShadow: softShadow(5, '#FFFFFF'),
                }}
              />
              <span style={{ fontSize: 104, fontWeight: 600, letterSpacing: '-0.038em', color: INK }}>
                Solem
              </span>
            </div>

            <div
              style={{
                display: 'flex',
                flexDirection: 'column',
                alignItems: 'center',
                gap: 18,
                transform: `translateY(${mix(badgeP, 22, 0)}px)`,
                opacity: badgeP,
              }}
            >
              <AppStoreBadge locale={locale} scale={1.16} />
              <span style={{ fontSize: 23, fontWeight: 500, letterSpacing: '-0.01em', color: '#6B7280' }}>
                {c.urlText}
              </span>
            </div>
          </div>
        )}
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

// ---------------------------------------------------------------------------
// Audio Architecture: Licensed Electric Piano + Real Debussy / Light Rain Breakdown + Dry SFX
// (ZERO SFX on ending from T.claim onward!)
// ---------------------------------------------------------------------------
const DUCK_FRAMES = [T.push, T.turn, T.chip, T.swipe, T.wall, T.ruler, T.sound, T.flow, T.live, T.stats, T.awards, T.share];

const SFX_CUES: Cue[] = [
  // Beat 1: accelerating notification ticks + collapse
  { at: 24, ...sfx['kenney-interface-tick_001'], volume: db(-13), rate: 0.96 },
  { at: 46, ...sfx['kenney-interface-tick_001'], volume: db(-13), rate: 1.02 },
  { at: 62, ...sfx['kenney-interface-tick_001'], volume: db(-12), rate: 1.07 },
  { at: 76, ...sfx['kenney-interface-tick_001'], volume: db(-12), rate: 1.12 },
  { at: 88, ...sfx['kenney-interface-tick_001'], volume: db(-11), rate: 1.16 },
  { at: 130, ...sfx['mixkit-2384'], volume: db(-11), rate: 1.04 },

  // Beat 2 PushApart + Beat 3 ScaleJump + Beat 4 PullTilt (+8 dB downbeat!)
  { at: T.push + 24, ...sfx['mixkit-3124'], volume: db(-9), rate: 0.94 },
  { at: T.scale, ...sfx['mixkit-3124'], volume: db(-9), rate: 0.98 },
  { at: T.turn, ...sfx['kenney-interface-bong_001'], volume: db(-8), rate: 0.9 },

  // Beat 5 WhipGate & ChipBloom
  { at: T.chip - 6, ...sfx['mixkit-2384'], volume: db(-11), rate: 1.02 },
  { at: T.swipe - 16, ...sfx['kenney-interface-click_001'], volume: db(-10), rate: 1.0 },

  // Beat 6 real native swipes (sparse: swipe 1 & 3)
  { at: T.swipe + 24, ...sfx['mixkit-2384'], volume: db(-12), rate: 0.98 },
  { at: T.swipe + 104, ...sfx['mixkit-2384'], volume: db(-12), rate: 1.06 },

  // Beat 7 FloorTilt + Beat 8 DiveInto & sparse tactile ruler ticks
  { at: T.wall, ...sfx['mixkit-2384'], volume: db(-10), rate: 0.94 },
  { at: T.ruler + 16, ...sfx['kenney-interface-tick_001'], volume: db(-13), rate: 0.96 },
  { at: T.ruler + 42, ...sfx['kenney-interface-tick_001'], volume: db(-13), rate: 1.04 },
  { at: T.ruler + 68, ...sfx['kenney-interface-tick_001'], volume: db(-13), rate: 1.12 },
  { at: T.ruler + 140, ...sfx['kenney-interface-click_001'], volume: db(-10), rate: 1.0 },
  { at: T.ruler + 162, ...sfx['kenney-interface-click_001'], volume: db(-10), rate: 1.08 },

  // Beat 9 Sound type punch + Beat 10 TiltLift & Nature / Apple Music tab switches
  { at: T.soundType, ...sfx['mixkit-2384'], volume: db(-11), rate: 1.0 },
  { at: T.sound, ...sfx['mixkit-3124'], volume: db(-9), rate: 0.98 },
  { at: T.sound + 76, ...sfx['kenney-interface-click_001'], volume: db(-10), rate: 1.0 },
  { at: T.sound + 160, ...sfx['kenney-interface-click_001'], volume: db(-10), rate: 1.06 },

  // Beat 11 Deep Flow Play tap + Beat 12 RowTrack + Beat 14 Stats
  { at: T.flow + 10, ...sfx['mixkit-3124'], volume: db(-8), rate: 0.94 },
  { at: T.live - 10, ...sfx['mixkit-2384'], volume: db(-11), rate: 1.0 },
  { at: T.stats, ...sfx['mixkit-2384'], volume: db(-10), rate: 0.96 },
  { at: T.stats + 56, ...sfx['kenney-interface-tick_001'], volume: db(-13), rate: 1.0 },
  { at: T.stats + 70, ...sfx['kenney-interface-tick_001'], volume: db(-13), rate: 1.08 },

  // Beat 15 Achievements & Beat 16 Share (last SFX at 1664 — ending 1720..1800 is pure music!)
  { at: T.awards, ...sfx['mixkit-2384'], volume: db(-11), rate: 1.02 },
  { at: T.share, ...sfx['mixkit-2384'], volume: db(-12), rate: 0.96 },
];

export const FilmAudio: React.FC = () => (
  <>
    <Sequence from={15} durationInFrames={T.end - 15} layout="none" name="music-bed">
      <Audio
        src={staticFile('music/bed.mp3')}
        startFrom={Math.round(29.93 * 30)}
        volume={(local) => {
          const f = local + 15;
          const env = interpolate(f, [15, 30, 1750, 1799], [0, 1, 1, 0], {
            extrapolateLeft: 'clamp',
            extrapolateRight: 'clamp',
          });
          // Breath gap before frame 240 (+8 dB downbeat lift)
          let breath = 1;
          const distToTurn = T.turn - f;
          if (distToTurn > 0 && distToTurn <= 13) {
            breath = distToTurn > 10 ? (distToTurn - 10) / 3 : 0.08;
          }
          // Breakdown duck during Beat 10 real Soundscapes showcase (892..1136)
          const breakdown =
            f >= 886 && f <= 1148
              ? interpolate(f, [886, 904, 1126, 1148], [1, 0.12, 0.12, 1], {
                  extrapolateLeft: 'clamp',
                  extrapolateRight: 'clamp',
                })
              : 1;
          let duck = 1;
          for (const h of DUCK_FRAMES) {
            const t = f - h;
            if (t > -2 && t < 12) duck = Math.min(duck, 1 - 0.28 * (t < 0 ? (t + 2) / 2 : 1 - t / 12));
          }
          return 0.56 * env * breath * breakdown * duck;
        }}
      />
    </Sequence>

    {/* Real bundled Solem Soundscape #1: Debussy Clair de Lune (Classical tab) */}
    <Sequence from={T.sound + 4} durationInFrames={82} layout="none" name="solem-clair">
      <Audio
        src={staticFile('audio/clair.m4a')}
        volume={(local) =>
          0.84 *
          interpolate(local, [0, 8, 68, 81], [0, 1, 1, 0], {
            extrapolateLeft: 'clamp',
            extrapolateRight: 'clamp',
          })
        }
      />
    </Sequence>

    {/* Real bundled Solem Soundscape #2: Light Rain (Nature tab -> holds softly under Apple Music) */}
    <Sequence from={T.sound + 76} durationInFrames={150} layout="none" name="solem-rain">
      <Audio
        src={staticFile('audio/rain.m4a')}
        volume={(local) =>
          0.76 *
          interpolate(local, [0, 8, 134, 149], [0, 1, 1, 0], {
            extrapolateLeft: 'clamp',
            extrapolateRight: 'clamp',
          })
        }
      />
    </Sequence>

    <Cues cues={SFX_CUES} />
  </>
);

// ---------------------------------------------------------------------------
// Master Bilingual Film Orchestrator — 100% pure #FFFFFF ground, 0 glows
// ---------------------------------------------------------------------------
export const SolemFilm: React.FC<{ locale: Locale }> = ({ locale }) => {
  const frame = useCurrentFrame();
  let stage: React.ReactNode = null;

  if (frame < T.push) {
    stage = <Beat1Open locale={locale} />;
  } else if (frame < T.scale) {
    stage = <Beat2PushApart locale={locale} />;
  } else if (frame < T.turn) {
    stage = <Beat3Scale locale={locale} />;
  } else if (frame < T.wall - 6) {
    // Beat 4 PullTilt -> WhipGate (344..366) -> Beat 5 ChipBloom -> Beat 6 3D Swipe (240..557)
    stage = (
      <WhipGate
        at={T.chip - 12}
        dir="left"
        dur={10}
        dist={240}
        smear={22}
        land={8}
        enter={140}
        from={<Beat4HeroOrbit locale={locale} />}
        to={<Beat5And6 locale={locale} />}
      />
    );
  } else if (frame < T.ruler - 18) {
    // Beat 6 -> VelocityCut (558..569) -> Beat 7 FloorTilt 14-theme 3D wall (558..651)
    stage = (
      <VelocityCut
        at={T.wall - 6}
        dir="up"
        dur={5}
        land={6}
        smear={14}
        ground="#FFFFFF"
        from={<Beat6Swipe locale={locale} />}
        to={<Beat7FloorWall locale={locale} />}
      />
    );
  } else if (frame < T.soundType - 6) {
    // Beat 7 FloorTilt wall -> DiveInto Solar Horizon (652..670) -> Beat 8 Real Native Ruler & Tags (652..839)
    stage = (
      <DiveInto
        at={T.ruler - 18}
        dur={18}
        box={SOLAR_BOX}
        plate={1.85}
        carry={0}
        blur={6}
        soften={24}
        from={<Beat7FloorWall locale={locale} />}
        to={<Beat8RulerAndTags locale={locale} />}
      />
    );
  } else if (frame < T.sound) {
    // Beat 8 -> VelocityCut (840..851) -> Beat 9 Full-Frame Soundscapes Type Punch (840..891)
    stage = (
      <VelocityCut
        at={T.soundType - 6}
        dir="left"
        dur={5}
        land={6}
        smear={14}
        ground="#FFFFFF"
        from={<Beat8RulerAndTags locale={locale} />}
        to={<Beat9SoundType locale={locale} />}
      />
    );
  } else if (frame < T.flow - 14) {
    // Beat 9 Type Punch -> TiltLift (892..922) -> Beat 10 Real Native FocusSoundSheet (892..1121)
    stage = (
      <TiltLift
        at={T.sound}
        dur={9}
        settle={21}
        tilt={26}
        rise={0.58}
        smear={18}
        ground="#FFFFFF"
        from={<Beat9SoundType locale={locale} />}
        to={<Beat10Soundscapes locale={locale} />}
      />
    );
  } else if (frame < T.live - 14) {
    // Beat 10 Soundscapes -> WhipGate (1122..1144) -> Beat 11 Real Native Deep Flow (1122..1233)
    stage = (
      <WhipGate
        at={T.flow - 14}
        dir="right"
        dur={10}
        dist={240}
        smear={22}
        land={8}
        enter={140}
        from={<Beat10Soundscapes locale={locale} />}
        to={<Beat11DeepFlow locale={locale} />}
      />
    );
  } else if (frame < T.statsType) {
    // Beat 11 Deep Flow -> directional Push left (1234..1248) -> Beat 12 RowTrack Live Activity & Widgets (1234..1347)
    stage = (
      <Push
        start={T.live - 14}
        dur={14}
        dir="left"
        smear={18}
        from={<Beat11DeepFlow locale={locale} />}
        to={<LiveActivityRowTrack locale={locale} startAt={T.live} />}
      />
    );
  } else if (frame < T.awards - 14) {
    // Beat 13 Full-Frame Stats Type Punch -> TiltLift (1386..1416) -> Beat 14 Real Native Scrolling StatsView (1348..1521)
    stage = (
      <TiltLift
        at={T.stats}
        dur={9}
        settle={21}
        tilt={24}
        rise={0.55}
        smear={18}
        ground="#FFFFFF"
        from={<Beat13StatsType locale={locale} />}
        to={<Beat14Stats locale={locale} />}
      />
    );
  } else if (frame < T.share - 14) {
    // Beat 14 Stats -> Shove (1522..1538) -> Beat 15 DepthField Real Achievements & 360° 3D Medal (1522..1649)
    stage = (
      <Shove
        at={T.awards - 14}
        dir="left"
        bands={4}
        lag={1}
        dur={10}
        enterFrom="bottom"
        enter={0.2}
        land={10}
        smear={16}
        ground="#FFFFFF"
        from={<Beat14Stats locale={locale} />}
        to={<Beat15Achievements locale={locale} />}
      />
    );
  } else if (frame < T.claim) {
    // Beat 15 Achievements -> Push (1650..1664) -> Beat 16 Real Native FocusShareView (1650..1719)
    stage = (
      <Push
        start={T.share - 14}
        dur={14}
        dir="left"
        smear={14}
        from={<Beat15Achievements locale={locale} />}
        to={<Beat16Share locale={locale} />}
      />
    );
  } else {
    // Beat 17 Closing Claim (GradientPass) -> Solem App Icon + Available on the App Store
    stage = <Beat17Lockup locale={locale} />;
  }

  return (
    <AbsoluteFill>
      <Ground color="#FFFFFF" />
      {stage}
      <FilmAudio />
    </AbsoluteFill>
  );
};

export const Film: React.FC = () => <SolemFilm locale="en" />;
