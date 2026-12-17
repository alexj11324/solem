import { interpolate, spring } from "remotion";
import { FPS } from "./themeData";

export const SF_FONT =
  '-apple-system, BlinkMacSystemFont, "SF Pro Display", "SF Pro Text", "Helvetica Neue", system-ui, sans-serif';

export const clamp01 = (v: number): number => Math.min(1, Math.max(0, v));

export const prog = (frame: number, start: number, end: number): number => {
  if (end <= start) return frame >= end ? 1 : 0;
  return clamp01((frame - start) / (end - start));
};

export const easeOutCubic = (x: number): number => 1 - Math.pow(1 - clamp01(x), 3);

export const easeOutQuart = (x: number): number => 1 - Math.pow(1 - clamp01(x), 4);

export const easeInOutCubic = (x: number): number => {
  const t = clamp01(x);
  return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2;
};

export const smoothstep = (x: number): number => {
  const t = clamp01(x);
  return t * t * (3 - 2 * t);
};

export const lerp = (a: number, b: number, t: number): number => a + (b - a) * t;

/** Critically damped Apple-style UI spring (no distracting bounce). */
export const appleSpring = (
  frame: number,
  delayFrames = 0,
  config: { damping?: number; stiffness?: number; mass?: number } = {},
): number =>
  spring({
    fps: FPS,
    frame: Math.max(0, frame - delayFrames),
    config: {
      damping: config.damping ?? 24,
      stiffness: config.stiffness ?? 150,
      mass: config.mass ?? 1,
    },
  });

/** Clean entrance + exit opacity envelope for a scene or overlay. */
export const sceneFade = (
  localFrame: number,
  durationInFrames: number,
  fadeInFrames = 18,
  fadeOutFrames = 18,
): number => {
  const enter = fadeInFrames > 0 ? smoothstep(localFrame / fadeInFrames) : 1;
  const exit =
    fadeOutFrames > 0
      ? smoothstep((durationInFrames - localFrame) / fadeOutFrames)
      : 1;
  return Math.min(enter, exit);
};

export const clampInterpolate = (
  value: number,
  input: readonly number[],
  output: readonly number[],
): number =>
  interpolate(value, input, output, {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
