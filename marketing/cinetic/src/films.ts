// The films in this project. Each registers as its own composition (and is reachable by the Sheet).
import type React from 'react';
import { Film, FilmAudio, duration } from './films/main/Film';
import { Film as FilmZH, duration as durationZH } from './films/zh/Film';
import { ReelType, reelTypeDuration } from './films/library/ReelType';
import { ReelTurns, reelTurnsDuration } from './films/library/ReelTurns';
import { ReelFx, reelFxDuration } from './films/library/ReelFx';
import { ReelCamera, reelCameraDuration } from './films/library/ReelCamera';
import { ReelUi, reelUiDuration } from './films/library/ReelUi';
import { ReelHosts, reelHostsDuration } from './films/library/ReelHosts';
import { ReelObjects, reelObjectsDuration } from './films/library/ReelObjects';
import { ReelGrounds, reelGroundsDuration } from './films/library/ReelGrounds';
import { ReelDesigns, reelDesignsDuration } from './films/library/ReelDesigns';

export const FILMS: Record<string, { component: React.FC; duration: number; fps: number; width?: number; height?: number }> = {
  main: { component: Film, duration, fps: 30 },
  zh: { component: FilmZH, duration: durationZH, fps: 30 },
  'audio-only': { component: FilmAudio, duration, fps: 30, width: 16, height: 16 },
  'library-type': { component: ReelType, duration: reelTypeDuration, fps: 30 },
  'library-turns': { component: ReelTurns, duration: reelTurnsDuration, fps: 30 },
  'library-fx': { component: ReelFx, duration: reelFxDuration, fps: 30 },
  'library-camera': { component: ReelCamera, duration: reelCameraDuration, fps: 30 },
  'library-ui': { component: ReelUi, duration: reelUiDuration, fps: 30 },
  'library-hosts': { component: ReelHosts, duration: reelHostsDuration, fps: 30 },
  'library-objects': { component: ReelObjects, duration: reelObjectsDuration, fps: 30 },
  'library-grounds': { component: ReelGrounds, duration: reelGroundsDuration, fps: 30 },
  'library-designs': { component: ReelDesigns, duration: reelDesignsDuration, fps: 30 },
};
