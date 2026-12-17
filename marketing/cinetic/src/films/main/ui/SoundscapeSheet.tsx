import React from 'react';
import { Img, staticFile, useCurrentFrame } from 'remotion';
import { at, ease, mix, softShadow } from '../../../kit';
import { COPY, fontOf, type Locale, type SoundItem } from '../copy';

export type SoundTab = 'classical' | 'nature' | 'appleMusic';

const EqualizerBars: React.FC<{ active: boolean; color?: string }> = ({ active, color = '#D97706' }) => {
  const frame = useCurrentFrame();
  const heights = active
    ? [
        0.35 + 0.65 * Math.abs(Math.sin(frame * 0.24 + 0.2)),
        0.45 + 0.55 * Math.abs(Math.sin(frame * 0.31 + 1.4)),
        0.3 + 0.7 * Math.abs(Math.sin(frame * 0.27 + 2.6)),
      ]
    : [0.3, 0.5, 0.3];
  return (
    <div style={{ display: 'flex', alignItems: 'flex-end', gap: 4, height: 24 }}>
      {heights.map((h, i) => (
        <div
          key={i}
          style={{
            width: 4,
            height: Math.round(h * 22),
            borderRadius: 3,
            background: color,
          }}
        />
      ))}
    </div>
  );
};

/**
 * Oversized, phone-readable Soundscapes sheet (940 x 710) grounded on pure #FFFFFF.
 * Matches Build 6 tabs: Classical / Nature / Apple Music + real cover art + Silent button.
 */
export const SoundscapeSheet: React.FC<{
  locale: Locale;
  activeTab: SoundTab;
  selectedId: string;
  /** Frame when current tab was switched (drives crisp staggered row reveal). */
  tabSwitchedAt: number;
  volume?: number;
}> = ({ locale, activeTab, selectedId, tabSwitchedAt, volume = 0.72 }) => {
  const frame = useCurrentFrame();
  const c = COPY[locale];
  const ff = fontOf(locale);

  const items: SoundItem[] =
    activeTab === 'classical'
      ? c.classicalItems
      : activeTab === 'nature'
        ? c.natureItems
        : c.appleMusicItems;

  const tabKeys: SoundTab[] = ['classical', 'nature', 'appleMusic'];
  const tabLabels: Record<SoundTab, string> = {
    classical: c.tabs.classical,
    nature: c.tabs.nature,
    appleMusic: c.tabs.appleMusic,
  };

  return (
    <div
      style={{
        width: 960,
        height: 676,
        borderRadius: 42,
        background: '#FFFFFF',
        border: '1.5px solid rgba(17,19,24,0.09)',
        boxShadow: softShadow(6, '#FFFFFF'),
        fontFamily: ff,
        color: '#111318',
        padding: '34px 40px 32px',
        boxSizing: 'border-box',
        display: 'flex',
        flexDirection: 'column',
        position: 'relative',
        overflow: 'hidden',
      }}
    >
      {/* Top grab handle */}
      <div
        style={{
          width: 64,
          height: 6,
          borderRadius: 4,
          background: 'rgba(17,19,24,0.14)',
          alignSelf: 'center',
          marginBottom: 22,
        }}
      />

      {/* Header row: Title + Silent pill */}
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 24 }}>
        <span style={{ fontSize: 36, fontWeight: 620, letterSpacing: '-0.025em', color: '#111318' }}>
          {c.soundTitle}
        </span>
        <div
          style={{
            height: 46,
            padding: '0 22px',
            borderRadius: 999,
            background: '#F3F4F6',
            border: '1px solid rgba(17,19,24,0.07)',
            display: 'flex',
            alignItems: 'center',
            gap: 9,
            fontSize: 20,
            fontWeight: 540,
            color: '#4B5563',
          }}
        >
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.1" strokeLinecap="round">
            <path d="M11 5L6 9H2v6h4l5 4V5z" />
            <line x1="23" y1="9" x2="17" y2="15" />
            <line x1="17" y1="9" x2="23" y2="15" />
          </svg>
          <span>{c.silentLabel}</span>
        </div>
      </div>

      {/* 3-Tab Segmented Picker: Classical / Nature / Apple Music */}
      <div
        style={{
          display: 'grid',
          gridTemplateColumns: '1fr 1fr 1fr',
          gap: 6,
          padding: 6,
          borderRadius: 20,
          background: '#F2F3F6',
          marginBottom: 26,
        }}
      >
        {tabKeys.map((tab) => {
          const isActive = tab === activeTab;
          return (
            <div
              key={tab}
              style={{
                height: 54,
                borderRadius: 15,
                background: isActive ? '#FFFFFF' : 'transparent',
                boxShadow: isActive ? '0 3px 10px rgba(17,19,24,0.09), 0 0 0 1px rgba(17,19,24,0.04)' : 'none',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                gap: 8,
                fontSize: 22,
                fontWeight: isActive ? 620 : 500,
                color: isActive ? '#111318' : '#6B7280',
                whiteSpace: 'nowrap',
              }}
            >
              {tab === 'appleMusic' && (
                <svg width="18" height="18" viewBox="0 0 24 24" fill={isActive ? '#FA2D48' : '#9CA3AF'}>
                  <path d="M12 3v10.55A4 4 0 1 0 14 17V7h4V3h-6z" />
                </svg>
              )}
              <span>{tabLabels[tab]}</span>
            </div>
          );
        })}
      </div>

      {/* 2x2 Track Grid with real Solem cover artwork */}
      <div
        style={{
          display: 'grid',
          gridTemplateColumns: '1fr 1fr',
          gap: 18,
          flex: 1,
        }}
      >
        {items.map((item, idx) => {
          const isSelected = item.id === selectedId;
          const p = at(frame, tabSwitchedAt + idx * 2, 11, ease.out);
          return (
            <div
              key={item.id}
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: 18,
                padding: '16px 20px',
                borderRadius: 24,
                background: isSelected ? '#FBF7F1' : '#F8F9FA',
                border: isSelected ? '2px solid #D97706' : '1px solid rgba(17,19,24,0.06)',
                transform: `translateY(${mix(p, 16, 0)}px)`,
                opacity: p,
              }}
            >
              <Img
                src={staticFile(item.cover)}
                style={{
                  width: 84,
                  height: 84,
                  borderRadius: 18,
                  objectFit: 'cover',
                  flexShrink: 0,
                  boxShadow: '0 6px 14px rgba(17,19,24,0.14)',
                }}
              />
              <div style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', gap: 5 }}>
                <span
                  style={{
                    fontSize: 23,
                    fontWeight: 600,
                    letterSpacing: '-0.015em',
                    color: '#111318',
                    whiteSpace: 'nowrap',
                    overflow: 'hidden',
                    textOverflow: 'ellipsis',
                  }}
                >
                  {item.title}
                </span>
                <span
                  style={{
                    fontSize: 17,
                    fontWeight: 460,
                    color: '#6B7280',
                    whiteSpace: 'nowrap',
                    overflow: 'hidden',
                    textOverflow: 'ellipsis',
                  }}
                >
                  {item.subtitle}
                </span>
                {isSelected && (
                  <div style={{ width: '100%', height: 5, borderRadius: 99, background: 'rgba(217,119,6,0.16)', marginTop: 4, overflow: 'hidden' }}>
                    <div
                      style={{
                        width: `${Math.min(100, 14 + ((frame - tabSwitchedAt) / 95) * 82)}%`,
                        height: '100%',
                        borderRadius: 99,
                        background: activeTab === 'appleMusic' ? '#FA2D48' : '#D97706',
                      }}
                    />
                  </div>
                )}
              </div>
              <div style={{ flexShrink: 0, width: 32, display: 'flex', justifyContent: 'center' }}>
                {isSelected ? (
                  <EqualizerBars active={true} color={activeTab === 'appleMusic' ? '#FA2D48' : '#D97706'} />
                ) : (
                  <div style={{ width: 28, height: 28, borderRadius: 99, border: '1.5px solid rgba(17,19,24,0.14)' }} />
                )}
              </div>
            </div>
          );
        })}
      </div>

      {/* Bottom Volume Slider */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 18, marginTop: 22, padding: '0 6px' }}>
        <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#6B7280" strokeWidth="2.1" strokeLinecap="round">
          <path d="M11 5L6 9H2v6h4l5 4V5z" />
          <path d="M15.54 8.46a5 5 0 0 1 0 7.07" />
        </svg>
        <div style={{ flex: 1, height: 8, borderRadius: 99, background: '#EBEDF0', position: 'relative' }}>
          <div style={{ width: `${volume * 100}%`, height: '100%', borderRadius: 99, background: '#111318' }} />
          <div
            style={{
              position: 'absolute',
              left: `${volume * 100}%`,
              top: '50%',
              transform: 'translate(-50%, -50%)',
              width: 24,
              height: 24,
              borderRadius: 99,
              background: '#FFFFFF',
              border: '1.5px solid rgba(17,19,24,0.14)',
              boxShadow: '0 3px 8px rgba(17,19,24,0.16)',
            }}
          />
        </div>
        <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#6B7280" strokeWidth="2.1" strokeLinecap="round">
          <path d="M11 5L6 9H2v6h4l5 4V5z" />
          <path d="M15.54 8.46a5 5 0 0 1 0 7.07" />
          <path d="M19.07 4.93a10 10 0 0 1 0 14.14" />
        </svg>
      </div>
    </div>
  );
};
