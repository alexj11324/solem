import React from 'react';
import { softShadow } from '../../../kit';

/**
 * Clean Titanium iPhone 17 Pro frame grounded on pure #FFFFFF (zero radial glow).
 * Base screen resolution inside bezel is 390 x 844; `scale` maps cleanly to any display size.
 */
export const IPhoneFrame: React.FC<{
  scale?: number;
  lightStatusBar?: boolean;
  hideStatusBar?: boolean;
  shadowLevel?: number;
  children: React.ReactNode;
  style?: React.CSSProperties;
}> = ({ scale = 1, lightStatusBar = false, hideStatusBar = false, shadowLevel = 6, children, style }) => {
  const screenW = 390;
  const screenH = 844;
  const bezel = 13;
  const outerW = screenW + bezel * 2;
  const outerH = screenH + bezel * 2;
  const outerR = 64;
  const innerR = 52;
  const statusColor = lightStatusBar ? '#141519' : '#FFFFFF';

  return (
    <div
      style={{
        width: outerW * scale,
        height: outerH * scale,
        position: 'relative',
        flexShrink: 0,
        ...style,
      }}
    >
      <div
        style={{
          width: outerW,
          height: outerH,
          transform: `scale(${scale})`,
          transformOrigin: 'top left',
          borderRadius: outerR,
          background: 'linear-gradient(155deg, #3A3D45 0%, #1C1E23 32%, #13151A 72%, #2B2E36 100%)',
          padding: bezel,
          boxSizing: 'border-box',
          boxShadow: [
            softShadow(shadowLevel, '#FFFFFF'),
            'inset 0 0 0 1.5px rgba(255,255,255,0.22)',
            'inset 0 2px 3px rgba(255,255,255,0.16)',
          ].join(', '),
          position: 'relative',
        }}
      >
        {/* Subtle side titanium hardware keys */}
        <div style={{ position: 'absolute', left: -3, top: 162, width: 3, height: 34, borderRadius: '2px 0 0 2px', background: '#2C2F36' }} />
        <div style={{ position: 'absolute', left: -3, top: 214, width: 3, height: 62, borderRadius: '2px 0 0 2px', background: '#2C2F36' }} />
        <div style={{ position: 'absolute', left: -3, top: 290, width: 3, height: 62, borderRadius: '2px 0 0 2px', background: '#2C2F36' }} />
        <div style={{ position: 'absolute', right: -3, top: 238, width: 3, height: 88, borderRadius: '0 2px 2px 0', background: '#2C2F36' }} />

        {/* Screen viewport */}
        <div
          style={{
            width: screenW,
            height: screenH,
            borderRadius: innerR,
            overflow: 'hidden',
            position: 'relative',
            background: '#0D0E12',
            isolation: 'isolate',
          }}
        >
          {children}

          {/* Dynamic Island */}
          <div
            style={{
              position: 'absolute',
              top: 13,
              left: '50%',
              transform: 'translateX(-50%)',
              width: 118,
              height: 34,
              borderRadius: 20,
              background: '#090A0D',
              zIndex: 30,
              boxShadow: 'inset 0 0 0 1px rgba(255,255,255,0.06)',
            }}
          />

          {/* Status bar */}
          {!hideStatusBar && (
            <div
              style={{
                position: 'absolute',
                top: 16,
                left: 26,
                right: 24,
                height: 28,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                color: statusColor,
                fontFamily: 'Inter Variable, -apple-system, sans-serif',
                fontSize: 15,
                fontWeight: 600,
                letterSpacing: '-0.02em',
                zIndex: 25,
                pointerEvents: 'none',
              }}
            >
              <span>9:41</span>
              <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                {/* Signal bars */}
                <svg width="17" height="12" viewBox="0 0 17 12" fill={statusColor}>
                  <rect x="0" y="8" width="3" height="4" rx="1" />
                  <rect x="4.5" y="5.5" width="3" height="6.5" rx="1" />
                  <rect x="9" y="3" width="3" height="9" rx="1" />
                  <rect x="13.5" y="0.5" width="3" height="11.5" rx="1" />
                </svg>
                {/* Battery */}
                <svg width="26" height="12" viewBox="0 0 26 12" fill="none">
                  <rect x="0.75" y="0.75" width="21.5" height="10.5" rx="3" stroke={statusColor} strokeWidth="1.4" opacity="0.65" />
                  <rect x="2.6" y="2.6" width="17.8" height="6.8" rx="1.6" fill={statusColor} />
                  <path d="M23.5 4.2C24.4 4.5 24.8 5.2 24.8 6C24.8 6.8 24.4 7.5 23.5 7.8V4.2Z" fill={statusColor} opacity="0.65" />
                </svg>
              </div>
            </div>
          )}

          {/* Home Indicator */}
          <div
            style={{
              position: 'absolute',
              bottom: 8,
              left: '50%',
              transform: 'translateX(-50%)',
              width: 136,
              height: 5,
              borderRadius: 3,
              background: lightStatusBar ? 'rgba(18,20,24,0.34)' : 'rgba(255,255,255,0.44)',
              zIndex: 30,
              pointerEvents: 'none',
            }}
          />
        </div>
      </div>
    </div>
  );
};
