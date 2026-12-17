import React from 'react';
import { Img, staticFile, useCurrentFrame } from 'remotion';
import { at, ease, LightSweep, live, mix, softShadow } from '../../../kit';
import { COPY, fontOf, type Locale } from '../copy';
import { IPhoneFrame } from './IPhoneFrame';

const SHARE_ORBS = [
  'orbs/AmberSunOrb.png',
  'orbs/FocusOrb.png',
  'orbs/WaterOrb.png',
  'orbs/SimplexNoiseOrb.png',
  'orbs/MeshGradientOrb.png',
  'orbs/HeatmapOrb.png',
  'orbs/SpiralOrb.png',
  'orbs/DitheringOrb.png',
  'orbs/AmberSunOrb.png',
  'orbs/WaterOrb.png',
];

/**
 * Dark-mode Solem Achievements screen rendered inside IPhoneFrame (390 x 844).
 * Matches real Solem 1.0 Achievements hierarchy: Up Next, Limited Edition (Christmas 2026),
 * Sessions, Focus time, Daily streak.
 */
const AchievementsPhoneScreen: React.FC<{ locale: Locale }> = ({ locale }) => {
  const c = COPY[locale];
  const ff = fontOf(locale);

  return (
    <div
      style={{
        position: 'absolute',
        inset: 0,
        background: '#0F1014',
        color: '#F8F9FA',
        fontFamily: ff,
        padding: '66px 20px 26px',
        boxSizing: 'border-box',
        display: 'flex',
        flexDirection: 'column',
        gap: 18,
      }}
    >
      <div style={{ fontSize: 30, fontWeight: 680, letterSpacing: '-0.025em', paddingLeft: 4 }}>
        {c.achievementsTitle}
      </div>

      {/* Up Next card */}
      <div
        style={{
          background: '#191B22',
          borderRadius: 22,
          padding: '14px 16px',
          border: '1px solid rgba(255,255,255,0.08)',
          display: 'flex',
          alignItems: 'center',
          gap: 14,
        }}
      >
        <Img src={staticFile('awards/TenAward.png')} style={{ width: 58, height: 58, objectFit: 'contain' }} />
        <div style={{ flex: 1, display: 'flex', flexDirection: 'column', gap: 5 }}>
          <span style={{ fontSize: 12, fontWeight: 600, color: '#FBBF24' }}>{c.upNextLabel}</span>
          <span style={{ fontSize: 16, fontWeight: 620, color: '#FFFFFF' }}>{c.medalNames[1]}</span>
          <div style={{ width: '100%', height: 6, borderRadius: 99, background: 'rgba(255,255,255,0.12)', overflow: 'hidden' }}>
            <div style={{ width: '100%', height: '100%', background: '#FBBF24', borderRadius: 99 }} />
          </div>
        </div>
      </div>

      {/* Limited Edition: Christmas 2026 */}
      <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
        <span style={{ fontSize: 14, fontWeight: 600, color: 'rgba(255,255,255,0.6)', paddingLeft: 4 }}>
          {c.limitedEditionLabel}
        </span>
        <div
          style={{
            background: '#191B22',
            borderRadius: 22,
            padding: '12px 16px',
            border: '1px solid rgba(255,255,255,0.08)',
            display: 'flex',
            alignItems: 'center',
            gap: 14,
          }}
        >
          <Img src={staticFile('awards/Christmas2026.png')} style={{ width: 56, height: 56, objectFit: 'contain' }} />
          <div style={{ display: 'flex', flexDirection: 'column', gap: 3 }}>
            <span style={{ fontSize: 16, fontWeight: 620 }}>{c.christmasTitle}</span>
            <span style={{ fontSize: 12.5, color: 'rgba(255,255,255,0.58)' }}>{c.christmasSub}</span>
          </div>
        </div>
      </div>

      {/* Sessions Row */}
      <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
        <span style={{ fontSize: 14, fontWeight: 600, color: 'rgba(255,255,255,0.6)', paddingLeft: 4 }}>
          {c.sessionsSection}
        </span>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 10 }}>
          {['awards/FirstAward.png', 'awards/TenAward.png', 'awards/FiftyAward.png', 'awards/HundredAward.png'].map((src) => (
            <div
              key={src}
              style={{
                background: '#191B22',
                borderRadius: 18,
                padding: 8,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                border: '1px solid rgba(255,255,255,0.06)',
              }}
            >
              <Img src={staticFile(src)} style={{ width: 58, height: 58, objectFit: 'contain' }} />
            </div>
          ))}
        </div>
      </div>

      {/* Focus Time Row */}
      <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
        <span style={{ fontSize: 14, fontWeight: 600, color: 'rgba(255,255,255,0.6)', paddingLeft: 4 }}>
          {c.focusTimeSection}
        </span>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 10 }}>
          {['awards/HourOne.png', 'awards/HourFive.png', 'awards/HourTwentyFive.png', 'awards/HourHundred.png'].map((src) => (
            <div
              key={src}
              style={{
                background: '#191B22',
                borderRadius: 18,
                padding: 8,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                border: '1px solid rgba(255,255,255,0.06)',
              }}
            >
              <Img src={staticFile(src)} style={{ width: 58, height: 58, objectFit: 'contain' }} />
            </div>
          ))}
        </div>
      </div>

      {/* Daily Streak Row */}
      <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
        <span style={{ fontSize: 14, fontWeight: 600, color: 'rgba(255,255,255,0.6)', paddingLeft: 4 }}>
          {c.dailyStreakSection}
        </span>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 10 }}>
          {['awards/StreakThree.png', 'awards/StreakSeven.png', 'awards/StreakFourteen.png', 'awards/StreakThirty.png'].map((src) => (
            <div
              key={src}
              style={{
                background: '#191B22',
                borderRadius: 18,
                padding: 8,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                border: '1px solid rgba(255,255,255,0.06)',
              }}
            >
              <Img src={staticFile(src)} style={{ width: 58, height: 58, objectFit: 'contain' }} />
            </div>
          ))}
        </div>
      </div>
    </div>
  );
};

/**
 * Beat 13 Part A: Achievements phone on left + 4 large sculpted 3D medals with LightSweep on right.
 * Strictly pure #FFFFFF ground, zero radial glows.
 */
export const AchievementsShowcase: React.FC<{
  locale: Locale;
  startAt: number;
}> = ({ locale, startAt }) => {
  const frame = useCurrentFrame();
  const c = COPY[locale];
  const ff = fontOf(locale);

  const pPhone = at(frame, startAt + 2, 18, ease.out);
  const drift = live(frame, { drift: 4, push: 0.006, roll: 0.06, start: startAt, seed: 13 });

  const medals = [
    { src: 'awards/FirstAward.png', label: c.medalNames[0] },
    { src: 'awards/TenAward.png', label: c.medalNames[1] },
    { src: 'awards/HourTwentyFive.png', label: c.medalNames[2] },
    { src: 'awards/Christmas2026.png', label: c.medalNames[3] },
  ];

  return (
    <div
      style={{
        position: 'absolute',
        left: 178,
        right: 178,
        top: 216,
        bottom: 96,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-between',
        gap: 56,
        fontFamily: ff,
        transform: drift.transform,
      }}
    >
      {/* Left: Real dark-mode Achievements iPhone */}
      <div
        style={{
          transform: `translateY(${mix(pPhone, 36, 0)}px) scale(${mix(pPhone, 0.96, 1)})`,
          opacity: pPhone,
        }}
      >
        <IPhoneFrame scale={0.84} lightStatusBar={false} shadowLevel={6}>
          <AchievementsPhoneScreen locale={locale} />
        </IPhoneFrame>
      </div>

      {/* Right: 2x2 Oversized Sculpted 3D Medals on pure white cards */}
      <div
        style={{
          flex: 1,
          display: 'grid',
          gridTemplateColumns: '1fr 1fr',
          gap: 26,
        }}
      >
        {medals.map((m, idx) => {
          const mp = at(frame, startAt + 6 + idx * 4, 16, ease.out);
          const rotY = Math.sin((frame - startAt) * 0.065 + idx * 1.4) * 14;
          return (
            <div
              key={m.src}
              style={{
                transform: `translateY(${mix(mp, 30, 0)}px) scale(${mix(mp, 0.92, 1)})`,
                opacity: mp,
              }}
            >
              <LightSweep
                at={startAt + 22 + idx * 6}
                dur={14}
                w={492}
                h={320}
                radius={34}
                color="#FFFFFF"
                strength={0.65}
                style={{
                  background: '#FAFAFB',
                  border: '1.5px solid rgba(17,19,24,0.08)',
                  boxShadow: softShadow(3, '#FFFFFF'),
                  display: 'flex',
                  flexDirection: 'column',
                  alignItems: 'center',
                  justifyContent: 'center',
                  gap: 14,
                }}
              >
                <div style={{ perspective: 900 }}>
                  <Img
                    src={staticFile(m.src)}
                    style={{
                      width: 204,
                      height: 204,
                      objectFit: 'contain',
                      transform: `rotateY(${rotY}deg)`,
                      filter: 'drop-shadow(0 18px 24px rgba(17,19,24,0.18))',
                    }}
                  />
                </div>
                <span style={{ fontSize: 24, fontWeight: 580, letterSpacing: '-0.02em', color: '#111318' }}>
                  {m.label}
                </span>
              </LightSweep>
            </div>
          );
        })}
      </div>
    </div>
  );
};

/**
 * Beat 13 Part B: Warm Alabaster Share Card (full-circle payoff: 10 calm focus orbs
 * answering the opening notification pile).
 */
export const ShareCardStage: React.FC<{
  locale: Locale;
  startAt: number;
}> = ({ locale, startAt }) => {
  const frame = useCurrentFrame();
  const c = COPY[locale];
  const ff = fontOf(locale);

  const pCard = at(frame, startAt, 16, ease.out);
  const drift = live(frame, { drift: 4, push: 0.008, roll: 0.08, start: startAt, seed: 14 });

  return (
    <div
      style={{
        position: 'absolute',
        left: 176,
        top: 136,
        width: 780,
        height: 808,
        borderRadius: 48,
        background: '#F7F4EE',
        border: '1.5px solid rgba(17,19,24,0.08)',
        boxShadow: softShadow(6, '#FFFFFF'),
        padding: '48px 52px 44px',
        boxSizing: 'border-box',
        display: 'flex',
        flexDirection: 'column',
        justifyContent: 'space-between',
        fontFamily: ff,
        color: '#111318',
        transform: `translateY(${mix(pCard, 40, 0)}px) scale(${mix(pCard, 0.94, 1)}) ${drift.transform}`,
        opacity: pCard,
      }}
    >
      {/* Top Share Card Header */}
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <span style={{ fontSize: 23, fontWeight: 560, color: '#6B665D' }}>{c.shareHeader}</span>
        <Img src={staticFile('brand/SolemMark.png')} style={{ width: 42, height: 42, borderRadius: 12 }} />
      </div>

      {/* Main Stats Lockup */}
      <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
        <span style={{ fontSize: 70, fontWeight: 620, letterSpacing: '-0.035em', lineHeight: 1.06, color: '#111318' }}>
          {c.shareTotal}
        </span>
        <span style={{ fontSize: 28, fontWeight: 500, color: '#6B665D' }}>{c.shareSub}</span>
      </div>

      {/* 10 Real Focus Orbs (5 x 2 grid) */}
      <div
        style={{
          display: 'grid',
          gridTemplateColumns: 'repeat(5, 1fr)',
          gap: 22,
          padding: '14px 0',
        }}
      >
        {SHARE_ORBS.map((src, idx) => {
          const op = at(frame, startAt - 4 + idx * 1.8, 10, ease.back);
          return (
            <div
              key={`${src}-${idx}`}
              style={{
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                transform: `scale(${op})`,
                opacity: Math.min(1, op * 1.4),
              }}
            >
              <Img
                src={staticFile(src)}
                style={{
                  width: 112,
                  height: 112,
                  borderRadius: 112,
                  objectFit: 'cover',
                  boxShadow: '0 10px 20px rgba(24,20,14,0.14)',
                }}
              />
            </div>
          );
        })}
      </div>

      {/* Bottom Footer */}
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          borderTop: '1px solid rgba(17,19,24,0.08)',
          paddingTop: 22,
        }}
      >
        <span style={{ fontSize: 21, fontWeight: 540, color: '#6B665D' }}>{c.shareFooter}</span>
        <span style={{ fontSize: 21, fontWeight: 540, color: '#9C968B' }}>{c.urlText}</span>
      </div>
    </div>
  );
};
