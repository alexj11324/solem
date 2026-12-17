import React from 'react';
import { Img, OffthreadVideo, Sequence, staticFile } from 'remotion';
import { softShadow } from '../../../kit';
import type { Locale } from '../copy';

export type SimScene =
  | 'amber-hero'
  | 'home-swipe'
  | 'ruler-tags'
  | 'soundscapes'
  | 'deep-flow'
  | 'stats'
  | 'achievements'
  | 'share';

/**
 * Sleek Titanium iPhone 18 Pro Max bezel wrapping 100% REAL native iOS Simulator recordings.
 * Uses <Sequence from={from}> so <OffthreadVideo> always maps composition frames to valid
 * 0..duration local clip timestamps with zero EOF stalls and zero black frames (poster fallback under video).
 */
export const SimPhone: React.FC<{
  locale: Locale;
  scene: SimScene;
  /** Composition frame where clip playback starts (usually beat start minus transition lead-in). */
  from: number;
  /** Offset into the recorded Simulator MP4 in 30fps frames (default 0). */
  offset?: number;
  /** Optional playback speed multiplier (e.g. 1.25 for snappy ruler/medal pacing). */
  playbackRate?: number;
  /** Render live video (true) or poster PNG fallback (false). */
  useVideo?: boolean;
  /** Logical scale where 1.0 = 416 x 872 px outer chassis. */
  scale?: number;
  shadowLevel?: number;
  style?: React.CSSProperties;
}> = ({ locale, scene, from, offset = 0, playbackRate = 1, useVideo = true, scale = 1, shadowLevel = 7, style }) => {
  const screenW = 390;
  const screenH = 846; // exact 586:1272 aspect ratio of Simulator captures
  const bezel = 13;
  const outerW = screenW + bezel * 2;
  const outerH = screenH + bezel * 2;
  const outerR = 64;
  const innerR = 52;

  const mp4 = `sim/${locale}/${scene}.mp4`;
  const poster = `sim/${locale}/${scene}.png`;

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
          background: 'linear-gradient(155deg, #3D4048 0%, #1C1E24 30%, #121418 72%, #2C2F37 100%)',
          padding: bezel,
          boxSizing: 'border-box',
          boxShadow: [
            softShadow(shadowLevel, '#FFFFFF'),
            'inset 0 0 0 1.5px rgba(255,255,255,0.24)',
            'inset 0 2px 3px rgba(255,255,255,0.18)',
          ].join(', '),
          position: 'relative',
        }}
      >
        {/* Subtle titanium side hardware keys */}
        <div style={{ position: 'absolute', left: -3, top: 162, width: 3, height: 34, borderRadius: '2px 0 0 2px', background: '#2C2F36' }} />
        <div style={{ position: 'absolute', left: -3, top: 214, width: 3, height: 62, borderRadius: '2px 0 0 2px', background: '#2C2F36' }} />
        <div style={{ position: 'absolute', left: -3, top: 290, width: 3, height: 62, borderRadius: '2px 0 0 2px', background: '#2C2F36' }} />
        <div style={{ position: 'absolute', right: -3, top: 238, width: 3, height: 88, borderRadius: '0 2px 2px 0', background: '#2C2F36' }} />

        {/* Real Native Simulator Screen Viewport */}
        <div
          style={{
            width: screenW,
            height: screenH,
            borderRadius: innerR,
            overflow: 'hidden',
            position: 'relative',
            background: '#0D0E12',
          }}
        >
          <Img
            src={staticFile(poster)}
            style={{ position: 'absolute', inset: 0, width: '100%', height: '100%', objectFit: 'cover' }}
          />
          {useVideo && (
            <Sequence from={from} layout="none">
              <OffthreadVideo
                src={staticFile(mp4)}
                startFrom={Math.max(0, offset)}
                playbackRate={playbackRate}
                muted
                style={{ position: 'absolute', inset: 0, width: '100%', height: '100%', objectFit: 'cover' }}
              />
            </Sequence>
          )}
        </div>
      </div>
    </div>
  );
};
