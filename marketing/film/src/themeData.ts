export interface CuratedTheme {
  id: string;
  title: string;
  isFree: boolean;
  /** Matches SolemTheme.timerScheme in Solem/Views/LiquidGlass.swift */
  timerScheme: "light" | "dark";
  accent: string;
  hasPhoneVideo?: boolean;
}

/**
 * Exact 14 curated pure-Metal focus themes in Solem 1.0 (Shared/ContentCatalog.swift -> isFocusCurated).
 */
export const CURATED_THEMES: CuratedTheme[] = [
  {
    id: "tidalDots",
    title: "Tidal Dots",
    isFree: false,
    timerScheme: "dark",
    accent: "#7fb8b0",
    hasPhoneVideo: true,
  },
  {
    id: "eclipseMist",
    title: "Eclipse Mist",
    isFree: false,
    timerScheme: "dark",
    accent: "#b8b8bc",
    hasPhoneVideo: true,
  },
  {
    id: "nocturneGrain",
    title: "Nocturne Grain",
    isFree: true,
    timerScheme: "dark",
    accent: "#e0a875",
    hasPhoneVideo: true,
  },
  {
    id: "architecturalGlass",
    title: "Architectural Glass",
    isFree: false,
    timerScheme: "dark",
    accent: "#72a6b2",
    hasPhoneVideo: true,
  },
  {
    id: "brushedTitanium",
    title: "Brushed Titanium",
    isFree: false,
    timerScheme: "dark",
    accent: "#a1a4ac",
  },
  {
    id: "dusk",
    title: "Dusk",
    isFree: false,
    timerScheme: "light",
    accent: "#e0a875",
    hasPhoneVideo: true,
  },
  {
    id: "amberSun",
    title: "Amber Sun",
    isFree: false,
    timerScheme: "light",
    accent: "#ff9d3b",
    hasPhoneVideo: true,
  },
  {
    id: "solarHorizon",
    title: "Solar Horizon",
    isFree: false,
    timerScheme: "dark",
    accent: "#e8a87c",
    hasPhoneVideo: true,
  },
  {
    id: "silkRibbon",
    title: "Silk Ribbon",
    isFree: false,
    timerScheme: "dark",
    accent: "#6db3a8",
  },
  {
    id: "zenRipple",
    title: "Zen Ripple",
    isFree: false,
    timerScheme: "dark",
    accent: "#7aaea8",
  },
  {
    id: "breatheHalo",
    title: "Breathing Halo",
    isFree: false,
    timerScheme: "dark",
    accent: "#78d2e6",
  },
  {
    id: "warmPrism",
    title: "Warm Prism",
    isFree: false,
    timerScheme: "dark",
    accent: "#d68c4c",
  },
  {
    id: "auroraSilk",
    title: "Aurora Silk",
    isFree: false,
    timerScheme: "dark",
    accent: "#4bb8b0",
    hasPhoneVideo: true,
  },
  {
    id: "curlInk",
    title: "Curl Ink",
    isFree: true,
    timerScheme: "light",
    accent: "#9a9894",
    hasPhoneVideo: true,
  },
];

export const THEME_BY_ID: Record<string, CuratedTheme> = Object.fromEntries(
  CURATED_THEMES.map((t) => [t.id, t]),
);

export interface SoundscapeTrack {
  id: string;
  title: string;
  subtitle: string;
  cover: string;
  category: "classical" | "nature";
}

export const CLASSICAL_TRACKS: SoundscapeTrack[] = [
  {
    id: "pianoSatie",
    title: "Still Piano",
    subtitle: "Erik Satie · Gymnopédie No. 3",
    cover: "covers/cover-pianoSatie.jpg",
    category: "classical",
  },
  {
    id: "pianoClair",
    title: "Clair de Lune",
    subtitle: "Claude Debussy · Solo Piano",
    cover: "covers/cover-pianoClair.jpg",
    category: "classical",
  },
  {
    id: "pianoNocturne",
    title: "Dusk Piano",
    subtitle: "Erik Satie · Gnossienne No. 1",
    cover: "covers/cover-pianoNocturne.jpg",
    category: "classical",
  },
  {
    id: "pianoReverie",
    title: "Rêverie",
    subtitle: "Claude Debussy · Solo Piano",
    cover: "covers/cover-pianoReverie.jpg",
    category: "classical",
  },
  {
    id: "pianoChopin18",
    title: "Evening Nocturne",
    subtitle: "Frédéric Chopin · Op. 62 No. 2",
    cover: "covers/cover-pianoChopin18.jpg",
    category: "classical",
  },
  {
    id: "pianoChopin16",
    title: "Velvet Nocturne",
    subtitle: "Frédéric Chopin · Op. 55 No. 2",
    cover: "covers/cover-pianoChopin16.jpg",
    category: "classical",
  },
];

export const NATURE_TRACKS: SoundscapeTrack[] = [
  {
    id: "lightRain",
    title: "Light Rain",
    subtitle: "Soft steady rainfall",
    cover: "covers/cover-lightRain.jpg",
    category: "nature",
  },
  {
    id: "rainWindow",
    title: "Rain on Glass",
    subtitle: "Cozy rain against the window",
    cover: "covers/cover-rainWindow.jpg",
    category: "nature",
  },
  {
    id: "oceanWaves",
    title: "Ocean Waves",
    subtitle: "Slow coastal swells",
    cover: "covers/cover-oceanWaves.jpg",
    category: "nature",
  },
  {
    id: "windTrees",
    title: "Forest Wind",
    subtitle: "Breeze through pines",
    cover: "covers/cover-windTrees.jpg",
    category: "nature",
  },
  {
    id: "campfire",
    title: "Fireplace",
    subtitle: "Warm crackling hearth",
    cover: "covers/cover-campfire.jpg",
    category: "nature",
  },
  {
    id: "quietLibrary",
    title: "Quiet Library",
    subtitle: "Soft study room ambience",
    cover: "covers/cover-quietLibrary.jpg",
    category: "nature",
  },
];

export const FPS = 60;
export const TOTAL_DURATION_SEC = 60;
export const TOTAL_FRAMES = FPS * TOTAL_DURATION_SEC; // 3600

export const ACTS = {
  opening: { start: 0, duration: 360 }, // 0:00 - 0:06
  themes: { start: 360, duration: 600 }, // 0:06 - 0:16
  pace: { start: 960, duration: 480 }, // 0:16 - 0:24
  soundscapes: { start: 1440, duration: 480 }, // 0:24 - 0:32
  flowLive: { start: 1920, duration: 540 }, // 0:32 - 0:41
  statsSync: { start: 2460, duration: 480 }, // 0:41 - 0:49
  awardsShare: { start: 2940, duration: 390 }, // 0:49 - 0:55.5
  finale: { start: 3330, duration: 270 }, // 0:55.5 - 1:00
} as const;
