import React from 'react';
import { softShadow } from '../../../kit';
import { COPY, fontOf, type Locale } from '../copy';

/**
 * Crisp official-style "Available on the App Store" vector badge grounded on pure #FFFFFF.
 */
export const AppStoreBadge: React.FC<{ locale: Locale; scale?: number }> = ({ locale, scale = 1 }) => {
  const c = COPY[locale];
  const ff = fontOf(locale);
  return (
    <div
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: 16 * scale,
        padding: `${15 * scale}px ${30 * scale}px`,
        borderRadius: 18 * scale,
        background: '#111318',
        color: '#FFFFFF',
        border: '1px solid rgba(255,255,255,0.12)',
        boxShadow: softShadow(4, '#FFFFFF'),
        fontFamily: ff,
      }}
    >
      {/* Clean vector Apple mark */}
      <svg width={32 * scale} height={38 * scale} viewBox="0 0 384 512" fill="#FFFFFF" style={{ flexShrink: 0, marginTop: -2 * scale }}>
        <path d="M318.7 268.7c-.2-36.7 16.4-64.4 50-84.8-18.8-26.9-47.2-41.7-84.7-44.6-35.5-2.8-74.3 20.7-88.5 20.7-15 0-49.4-19.7-76.4-19.7C63.3 141.2 4 184.8 4 273.5q0 39.3 14.4 81.2c12.8 36.7 59 126.7 107.2 125.2 25.2-.6 43-17.9 75.8-17.9 31.8 0 48.3 17.9 76.4 17.9 48.6-.7 90.4-82.5 102.6-119.3-65.2-30.7-61.7-90-61.7-91.9zm-56.6-164.2c27.3-32.4 24.8-61.9 24-72.5-24.1 1.4-52 16.4-67.9 34.9-17.5 19.8-27.8 44.3-25.6 71.9 26.1 2 49.9-11.4 69.5-34.3z" />
      </svg>
      <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'flex-start', lineHeight: 1.12 }}>
        <span style={{ fontSize: 15 * scale, fontWeight: 500, letterSpacing: '0.01em', color: 'rgba(255,255,255,0.82)' }}>
          {c.appStoreTop}
        </span>
        <span style={{ fontSize: 30 * scale, fontWeight: 620, letterSpacing: '-0.025em', color: '#FFFFFF', marginTop: 1 }}>
          {c.appStoreBottom}
        </span>
      </div>
    </div>
  );
};
