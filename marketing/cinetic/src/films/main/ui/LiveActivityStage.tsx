import React from 'react';
import { Img, staticFile, useCurrentFrame } from 'remotion';
import { RowTrack, softShadow } from '../../../kit';
import { COPY, fontOf, type Locale } from '../copy';

/**
 * Beat 12: Horizontal RowTrack glide across Solem's REAL widget aesthetics:
 * 1) Authentic Dynamic Island expanded pill (matches SolemWidgets/TimerLiveActivity.swift)
 * 2) Authentic warm cream paper LockScreenTimer (#FFF4E3 paper, #381E0F ink, AmberSun focus sun!)
 * 3) Authentic Home Screen focus & daily streak widget card
 */
export const LiveActivityRowTrack: React.FC<{
  locale: Locale;
  startAt: number;
}> = ({ locale, startAt }) => {
  const frame = useCurrentFrame();
  const c = COPY[locale];
  const ff = fontOf(locale);
  const local = Math.max(0, frame - startAt);

  const secsPassed = Math.floor(local / 30);
  const secVal = Math.max(52, 57 - secsPassed);
  const clockText = `24:${String(secVal).padStart(2, '0')}`;
  const endsAtText = locale === 'zh' ? '结束于 10:06' : 'Ends at 10:06';

  const islandCard = (
    <div
      style={{
        width: 720,
        height: 310,
        borderRadius: 68,
        background: '#0D0E12',
        color: '#FFFFFF',
        padding: '38px 46px',
        boxSizing: 'border-box',
        display: 'flex',
        flexDirection: 'column',
        justifyContent: 'space-between',
        boxShadow: softShadow(6, '#FFFFFF'),
        fontFamily: ff,
      }}
    >
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <span style={{ fontSize: 28, fontWeight: 560, color: '#FFFFFF' }}>{c.focusingStatus}</span>
        <span style={{ fontSize: 25, fontWeight: 480, color: 'rgba(255,255,255,0.58)' }}>{endsAtText}</span>
      </div>
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 22 }}>
          <Img src={staticFile('orbs/AmberSunOrb.png')} style={{ width: 92, height: 92, borderRadius: 92 }} />
          <span
            style={{
              fontSize: 78,
              fontWeight: 600,
              letterSpacing: '-0.03em',
              fontVariantNumeric: 'tabular-nums',
              color: '#FBBF24',
            }}
          >
            {clockText}
          </span>
        </div>
        <span style={{ fontSize: 24, fontWeight: 500, color: 'rgba(255,255,255,0.72)' }}>{c.clairPill}</span>
      </div>
    </div>
  );

  // Authentic SolemWidgets/TimerLiveActivity.swift LockScreenTimer: warm cream paper #FFF4E3 + espresso ink #381E0F!
  const lockScreenCard = (
    <div
      style={{
        width: 780,
        height: 310,
        borderRadius: 56,
        background: '#FFF4E3',
        color: '#381E0F',
        padding: '44px 52px',
        boxSizing: 'border-box',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-between',
        position: 'relative',
        overflow: 'hidden',
        border: '1px solid rgba(56,30,15,0.08)',
        boxShadow: softShadow(6, '#FFFFFF'),
        fontFamily: ff,
      }}
    >
      <div style={{ display: 'flex', flexDirection: 'column', gap: 8, position: 'relative', zIndex: 2 }}>
        <span style={{ fontSize: 30, fontWeight: 620, color: 'rgba(56,30,15,0.76)' }}>{c.focusingStatus}</span>
        <span
          style={{
            fontSize: 104,
            fontWeight: 560,
            letterSpacing: '-0.035em',
            lineHeight: 1.0,
            fontVariantNumeric: 'tabular-nums',
            color: '#381E0F',
          }}
        >
          {clockText}
        </span>
      </div>
      <Img
        src={staticFile('orbs/AmberSunOrb.png')}
        style={{
          width: 260,
          height: 260,
          borderRadius: 260,
          objectFit: 'cover',
          marginRight: -34,
          boxShadow: '0 14px 34px rgba(217,119,6,0.22)',
        }}
      />
    </div>
  );

  const widgetsPairCard = (
    <div
      style={{
        width: 720,
        height: 310,
        display: 'flex',
        gap: 28,
        fontFamily: ff,
      }}
    >
      <div
        style={{
          flex: 1,
          borderRadius: 48,
          background: '#FFFFFF',
          border: '1.5px solid rgba(17,19,24,0.09)',
          boxShadow: softShadow(5, '#FFFFFF'),
          padding: '34px 32px',
          boxSizing: 'border-box',
          display: 'flex',
          flexDirection: 'column',
          justifyContent: 'space-between',
        }}
      >
        <Img src={staticFile('orbs/FocusOrb.png')} style={{ width: 78, height: 78, borderRadius: 24 }} />
        <div style={{ display: 'flex', flexDirection: 'column', gap: 4 }}>
          <span style={{ fontSize: 22, fontWeight: 520, color: '#6B7280' }}>{c.todayWidgetTitle}</span>
          <span style={{ fontSize: 40, fontWeight: 620, letterSpacing: '-0.03em', color: '#111318' }}>
            {c.todayWidgetValue}
          </span>
        </div>
      </div>

      <div
        style={{
          flex: 1,
          borderRadius: 48,
          background: '#111318',
          color: '#FFFFFF',
          boxShadow: softShadow(5, '#FFFFFF'),
          padding: '34px 32px',
          boxSizing: 'border-box',
          display: 'flex',
          flexDirection: 'column',
          justifyContent: 'space-between',
        }}
      >
        <Img src={staticFile('awards/StreakSeven.png')} style={{ width: 84, height: 84, objectFit: 'contain' }} />
        <div style={{ display: 'flex', flexDirection: 'column', gap: 4 }}>
          <span style={{ fontSize: 22, fontWeight: 520, color: 'rgba(255,255,255,0.65)' }}>{c.streakWidgetTitle}</span>
          <span style={{ fontSize: 40, fontWeight: 620, letterSpacing: '-0.03em', color: '#FFFFFF' }}>
            {c.streakWidgetValue}
          </span>
        </div>
      </div>
    </div>
  );

  return (
    <RowTrack
      items={[islandCard, lockScreenCard, widgetsPairCard]}
      at={startAt}
      dur={96}
      from={0.18}
      to={1.82}
      itemW={760}
      gap={72}
      y={540}
      power={1.55}
      smear={4}
      ground="#FFFFFF"
    />
  );
};
