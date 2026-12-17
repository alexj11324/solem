import React from 'react';
import { Img, Loop, OffthreadVideo, staticFile } from 'remotion';
import { COPY, fontOf, THEME_BY_ID, type Locale } from '../copy';

/**
 * Decoupled Liquid Glass surface: never puts `backdrop-filter` around foreground text over <OffthreadVideo>
 * so Chromium swangle never drops text or progress ticks.
 */
export const GlassPill: React.FC<{
  lightTheme: boolean;
  active?: boolean;
  style?: React.CSSProperties;
  children: React.ReactNode;
}> = ({ lightTheme, active = false, style, children }) => {
  const bg = active
    ? lightTheme
      ? 'rgba(20,22,28,0.88)'
      : 'rgba(255,255,255,0.92)'
    : lightTheme
      ? 'rgba(255,255,255,0.58)'
      : 'rgba(20,22,30,0.46)';
  const border = active
    ? lightTheme
      ? 'rgba(255,255,255,0.22)'
      : 'rgba(255,255,255,0.85)'
    : lightTheme
      ? 'rgba(255,255,255,0.82)'
      : 'rgba(255,255,255,0.22)';
  const fg = active ? (lightTheme ? '#FFFFFF' : '#111318') : lightTheme ? '#14161C' : '#FFFFFF';

  return (
    <div
      style={{
        position: 'relative',
        borderRadius: 999,
        isolation: 'isolate',
        boxShadow: lightTheme
          ? '0 4px 16px rgba(17,19,24,0.10), inset 0 1px 0 rgba(255,255,255,0.9)'
          : '0 6px 20px rgba(0,0,0,0.28), inset 0 1px 0 rgba(255,255,255,0.28)',
        border: `1px solid ${border}`,
        background: bg,
        color: fg,
        ...style,
      }}
    >
      <div style={{ position: 'relative', zIndex: 2, transform: 'translateZ(0)', display: 'flex', alignItems: 'center', justifyContent: 'center', width: '100%', height: '100%' }}>
        {children}
      </div>
    </div>
  );
};

/**
 * 40 sculpted progress ticks arranged around Solem's rounded-capsule GlassCountdown.
 * Matches Solem's signature running/idle focus capsule.
 */
const CountdownTicks: React.FC<{
  progress: number;
  lightTheme: boolean;
  running: boolean;
  width: number;
  height: number;
}> = ({ progress, lightTheme, running, width, height }) => {
  const count = 40;
  const rx = width / 2 - 14;
  const ry = height / 2 - 14;
  const cx = width / 2;
  const cy = height / 2;
  const ticks: React.ReactNode[] = [];
  const filledCount = Math.round(progress * count);
  const activeColor = lightTheme ? '#181A20' : '#FFFFFF';
  const dimColor = lightTheme ? 'rgba(24,26,32,0.18)' : 'rgba(255,255,255,0.22)';

  for (let i = 0; i < count; i++) {
    // Superellipse perimeter around the capsule (starting at 12 o'clock clockwise)
    const theta = (i / count) * Math.PI * 2 - Math.PI / 2;
    const cos = Math.cos(theta);
    const sin = Math.sin(theta);
    const exp = 0.62;
    const px = cx + Math.sign(cos) * Math.pow(Math.abs(cos), exp) * rx;
    const py = cy + Math.sign(sin) * Math.pow(Math.abs(sin), exp) * ry;
    const deg = (theta * 180) / Math.PI + 90;
    const isLit = running ? i < filledCount : i % 2 === 0;
    const isQuarter = i % 10 === 0;
    ticks.push(
      <rect
        key={i}
        x={px - (isQuarter ? 1.5 : 1.1)}
        y={py - (isQuarter ? 6.5 : 4.5)}
        width={isQuarter ? 3 : 2.2}
        height={isQuarter ? 13 : 9}
        rx={1.5}
        fill={isLit ? activeColor : dimColor}
        opacity={isLit ? (running ? 0.94 : 0.45) : 0.4}
        transform={`rotate(${deg.toFixed(1)} ${px.toFixed(1)} ${py.toFixed(1)})`}
      />,
    );
  }
  return (
    <svg width={width} height={height} viewBox={`0 0 ${width} ${height}`} style={{ position: 'absolute', inset: 0, pointerEvents: 'none' }}>
      {ticks}
    </svg>
  );
};

export const LiveThemeBackdrop: React.FC<{
  themeId: string;
  useVideo?: boolean;
  startFrom?: number;
}> = ({ themeId, useVideo = true, startFrom = 0 }) => {
  const meta = THEME_BY_ID[themeId] ?? THEME_BY_ID.amberSun;
  const safeStart = Math.max(0, startFrom % 35);
  return (
    <div style={{ position: 'absolute', inset: 0, overflow: 'hidden', background: meta.light ? '#F5EFE6' : '#0E1016' }}>
      <Img
        src={staticFile(meta.still)}
        style={{ position: 'absolute', inset: 0, width: '100%', height: '100%', objectFit: 'cover' }}
      />
      {useVideo && meta.video && (
        <Loop durationInFrames={200} layout="none">
          <OffthreadVideo
            src={staticFile(meta.video)}
            startFrom={safeStart}
            muted
            style={{ position: 'absolute', inset: 0, width: '100%', height: '100%', objectFit: 'cover' }}
          />
        </Loop>
      )}
    </div>
  );
};

export type SolemTimerFaceProps = {
  locale: Locale;
  themeId: string;
  timeText: string;
  useVideo?: boolean;
  videoStartFrom?: number;
  running?: boolean;
  /** 0..1 chrome visibility (dissolves to 0 in distraction-free running flow). */
  chromeOpacity?: number;
  tagLabel?: string;
  tagColor?: string;
  autoRepeatOn?: boolean;
  autoRepeatCycleText?: string;
  soundLabel?: string;
  /** Optional theme name chip at top when swiping themes */
  themeBadge?: { name: string; free?: boolean; opacity: number };
  /** 0..1 remaining ticks progress */
  tickProgress?: number;
  /** Interactive tactile ruler (Beat 7) */
  ruler?: {
    /** Minutes scroll value (e.g. 25 -> 45 -> 65 for ∞) */
    scrollMinutes: number;
    isUnlimited?: boolean;
    visibleOpacity?: number;
  };
  /** Visual press state on play / tag / repeat / sound pill */
  playPress?: number;
  tagPress?: number;
  repeatPress?: number;
  soundPress?: number;
};

/**
 * Pixel-faithful Solem 1.0 iPhone screen (390 x 844 logical space).
 */
export const SolemTimerFace: React.FC<SolemTimerFaceProps> = ({
  locale,
  themeId,
  timeText,
  useVideo = true,
  videoStartFrom = 0,
  running = false,
  chromeOpacity = 1,
  tagLabel,
  tagColor = '#E88B2E',
  autoRepeatOn = false,
  autoRepeatCycleText,
  soundLabel,
  themeBadge,
  tickProgress = 0.96,
  ruler,
  playPress = 0,
  tagPress = 0,
  repeatPress = 0,
  soundPress = 0,
}) => {
  const c = COPY[locale];
  const meta = THEME_BY_ID[themeId] ?? THEME_BY_ID.amberSun;
  const light = meta.light;
  const ff = fontOf(locale);
  const fg = light ? '#14161C' : '#FFFFFF';
  const mutedFg = light ? 'rgba(20,22,28,0.68)' : 'rgba(255,255,255,0.74)';

  const capsuleW = 304;
  const capsuleH = 196;

  return (
    <div style={{ position: 'absolute', inset: 0, fontFamily: ff, color: fg, overflow: 'hidden' }}>
      <LiveThemeBackdrop themeId={themeId} useVideo={useVideo} startFrom={videoStartFrom} />

      {/* Subtle readability gradient at very top & bottom edges only (not a glow!) */}
      <div
        style={{
          position: 'absolute',
          inset: 0,
          background: light
            ? 'linear-gradient(180deg, rgba(255,255,255,0.18) 0%, transparent 24%, transparent 76%, rgba(255,255,255,0.22) 100%)'
            : 'linear-gradient(180deg, rgba(0,0,0,0.28) 0%, transparent 24%, transparent 74%, rgba(0,0,0,0.34) 100%)',
          pointerEvents: 'none',
        }}
      />

      {/* Top Toolbar (Tag left, Auto-Repeat + Settings right) */}
      {chromeOpacity > 0.01 && (
        <div
          style={{
            position: 'absolute',
            top: 66,
            left: 20,
            right: 20,
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            opacity: chromeOpacity,
            transform: `translateY(${(1 - chromeOpacity) * -10}px)`,
            zIndex: 10,
          }}
        >
          {/* Focus Tag Pill */}
          <GlassPill
            lightTheme={light}
            style={{
              height: 42,
              padding: '0 16px',
              transform: `scale(${1 - tagPress * 0.08})`,
            }}
          >
            <span style={{ width: 9, height: 9, borderRadius: 9, background: tagColor, marginRight: 9, flexShrink: 0 }} />
            <span style={{ fontSize: 15, fontWeight: 560, letterSpacing: '-0.01em', whiteSpace: 'nowrap' }}>
              {tagLabel ?? c.focusLabel}
            </span>
          </GlassPill>

          {/* Right controls: Auto-Repeat + Settings */}
          <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <GlassPill
              lightTheme={light}
              active={autoRepeatOn}
              style={{
                width: autoRepeatOn ? 116 : 42,
                height: 42,
                padding: autoRepeatOn ? '0 13px' : 0,
                transform: `scale(${1 - repeatPress * 0.09})`,
              }}
            >
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round">
                <path d="M17 2l4 4-4 4" />
                <path d="M3 11v-1a4 4 0 0 1 4-4h14" />
                <path d="M7 22l-4-4 4-4" />
                <path d="M21 13v1a4 4 0 0 1-4 4H3" />
              </svg>
              {autoRepeatOn && (
                <span style={{ marginLeft: 7, fontSize: 12.5, fontWeight: 600, whiteSpace: 'nowrap' }}>
                  {autoRepeatCycleText ?? c.autoRepeatOn}
                </span>
              )}
            </GlassPill>

            <GlassPill lightTheme={light} style={{ width: 42, height: 42 }}>
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.1" strokeLinecap="round">
                <line x1="4" y1="7" x2="20" y2="7" />
                <circle cx="9" cy="7" r="2.2" fill="currentColor" />
                <line x1="4" y1="17" x2="20" y2="17" />
                <circle cx="15" cy="17" r="2.2" fill="currentColor" />
              </svg>
            </GlassPill>
          </div>
        </div>
      )}

      {/* Optional subtle Theme Name pill during horizontal theme swipe */}
      {themeBadge && themeBadge.opacity > 0.01 && (
        <div
          style={{
            position: 'absolute',
            top: 132,
            left: '50%',
            transform: 'translateX(-50%)',
            opacity: themeBadge.opacity,
            zIndex: 12,
          }}
        >
          <GlassPill lightTheme={light} style={{ height: 34, padding: '0 15px' }}>
            <span style={{ fontSize: 13.5, fontWeight: 560, whiteSpace: 'nowrap' }}>{themeBadge.name}</span>
            {themeBadge.free && (
              <span
                style={{
                  marginLeft: 8,
                  padding: '2px 7px',
                  borderRadius: 99,
                  fontSize: 11,
                  fontWeight: 650,
                  background: light ? 'rgba(20,22,28,0.12)' : 'rgba(255,255,255,0.2)',
                }}
              >
                {c.freeLabel}
              </span>
            )}
          </GlassPill>
        </div>
      )}

      {/* Center Liquid Glass Countdown Capsule */}
      <div
        style={{
          position: 'absolute',
          left: '50%',
          top: ruler ? 336 : 386,
          transform: 'translate(-50%, -50%)',
          width: capsuleW,
          height: capsuleH,
          borderRadius: 68,
          isolation: 'isolate',
          background: light
            ? 'linear-gradient(165deg, rgba(255,255,255,0.68) 0%, rgba(255,255,255,0.42) 100%)'
            : 'linear-gradient(165deg, rgba(28,32,44,0.52) 0%, rgba(14,16,24,0.36) 100%)',
          border: light ? '1.2px solid rgba(255,255,255,0.88)' : '1.2px solid rgba(255,255,255,0.26)',
          boxShadow: light
            ? '0 22px 48px rgba(24,20,14,0.14), inset 0 1.5px 0 rgba(255,255,255,0.95)'
            : '0 24px 54px rgba(0,0,0,0.42), inset 0 1.5px 0 rgba(255,255,255,0.34)',
          zIndex: 10,
        }}
      >
        <CountdownTicks progress={tickProgress} lightTheme={light} running={running} width={capsuleW} height={capsuleH} />
        <div
          style={{
            position: 'relative',
            zIndex: 2,
            transform: 'translateZ(0)',
            width: '100%',
            height: '100%',
            display: 'flex',
            flexDirection: 'column',
            alignItems: 'center',
            justifyContent: 'center',
            gap: 2,
          }}
        >
          <span
            style={{
              fontSize: 14,
              fontWeight: 560,
              color: mutedFg,
              letterSpacing: '0.01em',
            }}
          >
            {ruler?.isUnlimited ? c.unlimitedLabel : running ? (tagLabel ?? c.focusLabel) : c.focusLabel}
          </span>
          <span
            style={{
              fontSize: timeText === '∞' ? 86 : 74,
              fontWeight: 520,
              lineHeight: 1.02,
              letterSpacing: '-0.035em',
              fontVariantNumeric: 'tabular-nums',
              color: fg,
            }}
          >
            {timeText}
          </span>
        </div>
      </div>

      {/* Tactile Duration Ruler (Beat 7 macro) */}
      {ruler && (ruler.visibleOpacity ?? 1) > 0.01 && (
        <div
          style={{
            position: 'absolute',
            left: 28,
            right: 28,
            top: 472,
            height: 92,
            borderRadius: 28,
            opacity: ruler.visibleOpacity ?? 1,
            background: light ? 'rgba(255,255,255,0.62)' : 'rgba(18,20,28,0.52)',
            border: light ? '1px solid rgba(255,255,255,0.85)' : '1px solid rgba(255,255,255,0.22)',
            boxShadow: 'inset 0 1px 0 rgba(255,255,255,0.32)',
            overflow: 'hidden',
            zIndex: 12,
          }}
        >
          {/* Moving minute tick track */}
          <div style={{ position: 'relative', width: '100%', height: '100%' }}>
            {(() => {
              const items: React.ReactNode[] = [];
              const centerPx = 167;
              const pxPerMin = 11.5;
              // Ticks from 5 to 60 min + infinity slot at 66
              for (let m = 5; m <= 66; m += 1) {
                const dx = (m - ruler.scrollMinutes) * pxPerMin;
                const x = centerPx + dx;
                if (x < -20 || x > 356) continue;
                const isMajor = m % 5 === 0 || m === 66;
                const isInf = m === 66;
                const dist = Math.abs(dx) / 160;
                const op = Math.max(0.15, 1 - dist * 0.85);
                items.push(
                  <div
                    key={m}
                    style={{
                      position: 'absolute',
                      left: x,
                      top: isMajor ? 18 : 28,
                      transform: 'translateX(-50%)',
                      display: 'flex',
                      flexDirection: 'column',
                      alignItems: 'center',
                      opacity: op,
                    }}
                  >
                    <div
                      style={{
                        width: isMajor ? 2.5 : 1.5,
                        height: isMajor ? 28 : 16,
                        borderRadius: 2,
                        background: Math.abs(dx) < 8 ? '#F59E0B' : fg,
                      }}
                    />
                    {isMajor && (
                      <span
                        style={{
                          marginTop: 7,
                          fontSize: isInf ? 17 : 12.5,
                          fontWeight: Math.abs(dx) < 8 ? 700 : 540,
                          color: Math.abs(dx) < 8 ? '#F59E0B' : mutedFg,
                          fontVariantNumeric: 'tabular-nums',
                        }}
                      >
                        {isInf ? '∞' : m}
                      </span>
                    )}
                  </div>,
                );
              }
              return items;
            })()}

            {/* Center indicator needle */}
            <div
              style={{
                position: 'absolute',
                left: '50%',
                top: 8,
                transform: 'translateX(-50%)',
                width: 3.5,
                height: 44,
                borderRadius: 3,
                background: '#F59E0B',
                boxShadow: '0 2px 8px rgba(245,158,11,0.45)',
              }}
            />
          </div>
        </div>
      )}

      {/* Play / Pause Button (hides cleanly in distraction-free mode) */}
      {chromeOpacity > 0.01 && !ruler && (
        <div
          style={{
            position: 'absolute',
            left: '50%',
            top: 560,
            transform: `translate(-50%, -50%) scale(${1 - playPress * 0.1})`,
            opacity: chromeOpacity,
            zIndex: 11,
          }}
        >
          <GlassPill
            lightTheme={light}
            style={{
              width: 78,
              height: 78,
            }}
          >
            <svg width="28" height="28" viewBox="0 0 24 24" fill="currentColor" style={{ marginLeft: 3 }}>
              <path d="M8 5.14v13.72a1 1 0 0 0 1.52.85l11.02-6.86a1 1 0 0 0 0-1.7L9.52 4.29A1 1 0 0 0 8 5.14z" />
            </svg>
          </GlassPill>
        </div>
      )}

      {/* Bottom Soundscape Pill */}
      {chromeOpacity > 0.01 && (
        <div
          style={{
            position: 'absolute',
            bottom: 44,
            left: '50%',
            transform: `translateX(-50%) translateY(${(1 - chromeOpacity) * 14}px) scale(${1 - soundPress * 0.07})`,
            opacity: chromeOpacity,
            zIndex: 10,
          }}
        >
          <GlassPill lightTheme={light} style={{ height: 46, padding: '0 20px' }}>
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" style={{ marginRight: 9 }}>
              <path d="M9 18V5l12-2v13" />
              <circle cx="6" cy="18" r="3" />
              <circle cx="18" cy="16" r="3" />
            </svg>
            <span style={{ fontSize: 15, fontWeight: 560, whiteSpace: 'nowrap' }}>{soundLabel ?? c.clairPill}</span>
          </GlassPill>
        </div>
      )}
    </div>
  );
};
