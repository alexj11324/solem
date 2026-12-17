import React from 'react';
import { Img, staticFile, useCurrentFrame } from 'remotion';
import { at, ease, live, mix, Odometer, softShadow } from '../../../kit';
import { COPY, fontOf, type Locale } from '../copy';

// Exact math: Work (135m) + Study (72m) + Reading (45m) = 252m = 4 hrs 12 min
const DAILY_BARS = [
  { work: 15, study: 10, reading: 0 }, // 25m
  { work: 25, study: 12, reading: 8 }, // 45m
  { work: 18, study: 12, reading: 0 }, // 30m
  { work: 34, study: 16, reading: 12 }, // 62m (peak day)
  { work: 28, study: 12, reading: 10 }, // 50m
  { work: 0, study: 10, reading: 5 }, // 15m
  { work: 15, study: 0, reading: 10 }, // 25m
];

// 24-hour distribution peaking cleanly at 9-11 AM (index 9, 10, 11)
const PEAK_HOURS = [
  0.04, 0.02, 0.02, 0.02, 0.04, 0.08, 0.18, 0.42, 0.68, 0.88, 1.0, 0.84,
  0.46, 0.52, 0.64, 0.58, 0.48, 0.32, 0.24, 0.36, 0.44, 0.28, 0.14, 0.06,
];

/**
 * Beat 12: Full editorial Stats & Insights board on pure #FFFFFF.
 * Includes Day/Week/Month/Year, Odometer total, stacked daily bars, exact tag breakdown,
 * Peak focus hours curve, Private iCloud Sync, and official Apple Health Mindful Minutes.
 */
export const StatsStage: React.FC<{
  locale: Locale;
  startAt: number;
}> = ({ locale, startAt }) => {
  const frame = useCurrentFrame();
  const c = COPY[locale];
  const ff = fontOf(locale);

  const pLeft = at(frame, startAt - 10, 14, ease.out);
  const pPeak = at(frame, startAt - 6, 14, ease.out);
  const pSync1 = at(frame, startAt + 42, 16, ease.out);
  const pSync2 = at(frame, startAt + 54, 16, ease.out);
  const drift = live(frame, { drift: 3.5, push: 0.006, roll: 0.06, start: startAt, seed: 12 });

  const tags = [
    { name: c.workLabel, time: c.tagWorkTime, pct: 54, color: '#E88B2E' },
    { name: c.studyLabel, time: c.tagStudyTime, pct: 29, color: '#3B82F6' },
    { name: c.readingLabel, time: c.tagReadingTime, pct: 17, color: '#10B981' },
  ];

  return (
    <div
      style={{
        position: 'absolute',
        left: 178,
        right: 178,
        top: 222,
        bottom: 98,
        fontFamily: ff,
        color: '#111318',
        display: 'grid',
        gridTemplateColumns: '1.22fr 0.92fr',
        gap: 28,
        transform: drift.transform,
      }}
    >
      {/* LEFT CARD: Weekly Focus Total + Stacked Daily Bars + Exact Tag Breakdown */}
      <div
        style={{
          background: '#FFFFFF',
          borderRadius: 38,
          border: '1.5px solid rgba(17,19,24,0.08)',
          boxShadow: softShadow(4, '#FFFFFF'),
          padding: '34px 38px',
          boxSizing: 'border-box',
          display: 'flex',
          flexDirection: 'column',
          justifyContent: 'space-between',
          transform: `translateY(${mix(pLeft, 28, 0)}px)`,
          opacity: pLeft,
        }}
      >
        {/* Top Row: Segmented Period Picker + Total Odometer */}
        <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', gap: 16 }}>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
            <div style={{ display: 'flex', alignItems: 'baseline', gap: 10 }}>
              <span style={{ fontSize: 64, fontWeight: 620, letterSpacing: '-0.035em', lineHeight: 1 }}>
                <Odometer value={4} from={0} start={startAt + 8} dur={26} />
              </span>
              <span style={{ fontSize: 32, fontWeight: 520, color: '#4B5563' }}>{c.hrsUnit}</span>
              <span style={{ fontSize: 64, fontWeight: 620, letterSpacing: '-0.035em', lineHeight: 1 }}>
                <Odometer value={12} from={0} start={startAt + 10} dur={30} />
              </span>
              <span style={{ fontSize: 32, fontWeight: 520, color: '#4B5563' }}>{c.minUnit}</span>
            </div>
            <span style={{ fontSize: 22, fontWeight: 500, color: '#6B7280' }}>{c.sessionsCountLabel}</span>
          </div>

          {/* Day / Week / Month / Year */}
          <div
            style={{
              display: 'flex',
              padding: 5,
              borderRadius: 16,
              background: '#F3F4F6',
              gap: 4,
            }}
          >
            {c.segments.map((seg, i) => {
              const active = i === 1; // Week
              return (
                <div
                  key={seg}
                  style={{
                    padding: '9px 16px',
                    borderRadius: 12,
                    background: active ? '#FFFFFF' : 'transparent',
                    boxShadow: active ? '0 2px 6px rgba(17,19,24,0.08)' : 'none',
                    fontSize: 18,
                    fontWeight: active ? 620 : 500,
                    color: active ? '#111318' : '#6B7280',
                  }}
                >
                  {seg}
                </div>
              );
            })}
          </div>
        </div>

        {/* 7-Day Stacked Bar Chart */}
        <div
          style={{
            height: 254,
            display: 'flex',
            alignItems: 'flex-end',
            justifyContent: 'space-between',
            gap: 20,
            padding: '16px 8px 6px',
            borderBottom: '1px solid rgba(17,19,24,0.07)',
          }}
        >
          {DAILY_BARS.map((d, idx) => {
            const barP = at(frame, startAt + 14 + idx * 3, 20, ease.out);
            const maxMin = 66;
            const totalH = 196;
            const workH = (d.work / maxMin) * totalH * barP;
            const studyH = (d.study / maxMin) * totalH * barP;
            const readH = (d.reading / maxMin) * totalH * barP;
            return (
              <div key={idx} style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 12 }}>
                <div
                  style={{
                    width: 48,
                    height: totalH,
                    display: 'flex',
                    flexDirection: 'column',
                    justifyContent: 'flex-end',
                    gap: 4,
                  }}
                >
                  {d.reading > 0 && <div style={{ width: '100%', height: Math.max(4, readH), borderRadius: 10, background: '#10B981' }} />}
                  {d.study > 0 && <div style={{ width: '100%', height: Math.max(4, studyH), borderRadius: 10, background: '#3B82F6' }} />}
                  {d.work > 0 && <div style={{ width: '100%', height: Math.max(4, workH), borderRadius: 10, background: '#E88B2E' }} />}
                </div>
                <span style={{ fontSize: 19, fontWeight: idx === 3 ? 650 : 500, color: idx === 3 ? '#111318' : '#6B7280' }}>
                  {c.days[idx]}
                </span>
              </div>
            );
          })}
        </div>

        {/* Exact Tag Distribution Table */}
        <div style={{ display: 'flex', flexDirection: 'column', gap: 14, marginTop: 8 }}>
          {tags.map((t, i) => {
            const tp = at(frame, startAt + 28 + i * 5, 16, ease.out);
            return (
              <div key={t.name} style={{ display: 'flex', alignItems: 'center', gap: 16 }}>
                <div style={{ width: 14, height: 14, borderRadius: 14, background: t.color, flexShrink: 0 }} />
                <span style={{ width: 120, fontSize: 22, fontWeight: 560, color: '#111318' }}>{t.name}</span>
                <div style={{ flex: 1, height: 11, borderRadius: 99, background: '#F1F2F5', overflow: 'hidden' }}>
                  <div style={{ width: `${t.pct * tp}%`, height: '100%', borderRadius: 99, background: t.color }} />
                </div>
                <span style={{ width: 118, textAlign: 'right', fontSize: 21, fontWeight: 600, color: '#111318', fontVariantNumeric: 'tabular-nums' }}>
                  {t.time}
                </span>
                <span style={{ width: 58, textAlign: 'right', fontSize: 19, fontWeight: 500, color: '#6B7280', fontVariantNumeric: 'tabular-nums' }}>
                  {t.pct}%
                </span>
              </div>
            );
          })}
        </div>
      </div>

      {/* RIGHT COLUMN: Peak Focus Hours + iCloud Sync & Apple Health */}
      <div style={{ display: 'flex', flexDirection: 'column', gap: 24 }}>
        {/* Peak Focus Hours Card */}
        <div
          style={{
            flex: 1,
            background: '#FFFFFF',
            borderRadius: 38,
            border: '1.5px solid rgba(17,19,24,0.08)',
            boxShadow: softShadow(4, '#FFFFFF'),
            padding: '32px 34px 28px',
            boxSizing: 'border-box',
            display: 'flex',
            flexDirection: 'column',
            justifyContent: 'space-between',
            transform: `translateY(${mix(pPeak, 28, 0)}px)`,
            opacity: pPeak,
          }}
        >
          <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
            <span style={{ fontSize: 24, fontWeight: 600, color: '#111318', letterSpacing: '-0.02em' }}>
              {c.peakHoursTitle}
            </span>
            <span style={{ fontSize: 29, fontWeight: 640, color: '#D97706', letterSpacing: '-0.02em' }}>
              {c.peakHoursCallout}
            </span>
            <span style={{ fontSize: 18, fontWeight: 480, color: '#6B7280' }}>{c.peakHoursSub}</span>
          </div>

          {/* 24-Hour Peak Curve Bars */}
          <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            <div style={{ height: 158, display: 'flex', alignItems: 'flex-end', gap: 6 }}>
              {PEAK_HOURS.map((v, hr) => {
                const hp = at(frame, startAt + 22 + hr * 1.1, 16, ease.out);
                const isPeak = hr >= 9 && hr <= 11;
                return (
                  <div
                    key={hr}
                    style={{
                      flex: 1,
                      height: `${Math.max(8, v * 100 * hp)}%`,
                      borderRadius: 6,
                      background: isPeak ? '#E88B2E' : '#E5E7EB',
                    }}
                  />
                );
              })}
            </div>
            <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 16, fontWeight: 520, color: '#9CA3AF', fontVariantNumeric: 'tabular-nums' }}>
              <span>0:00</span>
              <span>6:00</span>
              <span style={{ color: '#D97706', fontWeight: 650 }}>10:00</span>
              <span>18:00</span>
              <span>24:00</span>
            </div>
          </div>
        </div>

        {/* Private iCloud Sync Pill Card */}
        <div
          style={{
            height: 120,
            background: '#FFFFFF',
            borderRadius: 30,
            border: '1.5px solid rgba(17,19,24,0.08)',
            boxShadow: softShadow(3, '#FFFFFF'),
            padding: '0 28px',
            boxSizing: 'border-box',
            display: 'flex',
            alignItems: 'center',
            gap: 20,
            transform: `translateY(${mix(pSync1, 24, 0)}px)`,
            opacity: pSync1,
          }}
        >
          <div
            style={{
              width: 64,
              height: 64,
              borderRadius: 18,
              background: '#EFF6FF',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              flexShrink: 0,
            }}
          >
            <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="#2563EB" strokeWidth="2.1" strokeLinecap="round" strokeLinejoin="round">
              <path d="M17.5 19H9a7 7 0 1 1 6.71-9h1.79a4.5 4.5 0 1 1 0 9Z" />
            </svg>
          </div>
          <div style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', gap: 4 }}>
            <span style={{ fontSize: 23, fontWeight: 600, color: '#111318' }}>{c.icloudTitle}</span>
            <span style={{ fontSize: 17, fontWeight: 480, color: '#6B7280', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
              {c.icloudSub}
            </span>
          </div>
          <div
            style={{
              padding: '8px 16px',
              borderRadius: 999,
              background: '#ECFDF5',
              color: '#059669',
              fontSize: 17,
              fontWeight: 620,
              flexShrink: 0,
            }}
          >
            {c.syncedLabel}
          </div>
        </div>

        {/* Apple Health Mindful Minutes Card (Official AppleHealth.png icon) */}
        <div
          style={{
            height: 120,
            background: '#FFFFFF',
            borderRadius: 30,
            border: '1.5px solid rgba(17,19,24,0.08)',
            boxShadow: softShadow(3, '#FFFFFF'),
            padding: '0 28px',
            boxSizing: 'border-box',
            display: 'flex',
            alignItems: 'center',
            gap: 20,
            transform: `translateY(${mix(pSync2, 24, 0)}px)`,
            opacity: pSync2,
          }}
        >
          <Img
            src={staticFile('brand/AppleHealth.png')}
            style={{
              width: 64,
              height: 64,
              borderRadius: 16,
              objectFit: 'cover',
              flexShrink: 0,
              boxShadow: '0 4px 12px rgba(17,19,24,0.1)',
            }}
          />
          <div style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', gap: 4 }}>
            <span style={{ fontSize: 23, fontWeight: 600, color: '#111318' }}>{c.healthTitle}</span>
            <span style={{ fontSize: 17, fontWeight: 480, color: '#6B7280', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
              {c.healthSub}
            </span>
          </div>
          <div
            style={{
              padding: '8px 16px',
              borderRadius: 999,
              background: '#ECFDF5',
              color: '#059669',
              fontSize: 17,
              fontWeight: 620,
              flexShrink: 0,
            }}
          >
            {c.syncedLabel}
          </div>
        </div>
      </div>
    </div>
  );
};
