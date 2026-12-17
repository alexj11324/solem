export interface ThemeItem {
  id: string;
  title: string;
  tier: "Free" | "Pro";
}

export const FEATURED_THEMES: ThemeItem[] = [
  { id: "nocturneGrain", title: "Nocturne Grain", tier: "Free" },
  { id: "curlInk", title: "Curl Ink", tier: "Free" },
  { id: "amberSun", title: "Amber Sun", tier: "Pro" },
  { id: "flutedGlass", title: "Fluted Glass", tier: "Pro" },
  { id: "paperTexture", title: "Paper Texture", tier: "Pro" },
  { id: "water", title: "Water", tier: "Pro" },
  { id: "halftoneCmyk", title: "Halftone CMYK", tier: "Pro" },
  { id: "lensDistortion", title: "Lens Distortion", tier: "Pro" },
  { id: "heatmap", title: "Heatmap", tier: "Pro" },
  { id: "liquidMetal", title: "Liquid Metal", tier: "Pro" },
  { id: "staticMeshGradient", title: "Flowing Mesh", tier: "Pro" },
  { id: "godRays", title: "God Rays", tier: "Pro" },
];

export const EXTRA_THEMES: ThemeItem[] = [
  { id: "imageDithering", title: "Image Dithering", tier: "Pro" },
  { id: "halftoneDots", title: "Halftone Dots", tier: "Pro" },
  { id: "gemSmoke", title: "Gem Smoke", tier: "Pro" },
  { id: "meshGradient", title: "Mesh Gradient", tier: "Pro" },
  { id: "staticRadialGradient", title: "Radial Gradient", tier: "Pro" },
  { id: "sphereDithering", title: "Dithering", tier: "Pro" },
  { id: "grainGradient", title: "Grain Gradient", tier: "Pro" },
  { id: "dotOrbit", title: "Dot Orbit", tier: "Pro" },
  { id: "dotGrid", title: "Dot Grid", tier: "Pro" },
  { id: "warp", title: "Warp", tier: "Pro" },
  { id: "spiral", title: "Spiral", tier: "Pro" },
  { id: "swirl", title: "Swirl", tier: "Pro" },
  { id: "waves", title: "Waves", tier: "Pro" },
  { id: "neuroNoise", title: "Neuro Noise", tier: "Pro" },
  { id: "perlinNoise", title: "Perlin Noise", tier: "Pro" },
  { id: "voronoi", title: "Voronoi", tier: "Pro" },
  { id: "pulsingBorder", title: "Pulsing Border", tier: "Pro" },
  { id: "metaballs", title: "Metaballs", tier: "Pro" },
  { id: "colorPanels", title: "Color Panels", tier: "Pro" },
  { id: "smokeRing", title: "Smoke Ring", tier: "Pro" },
];

export type BillingCycle = "yearly" | "monthly" | "lifetime";

export const PRO_PLANS: Record<
  BillingCycle,
  { price: string; cadence: string; badge: string; desc: string; perk: string }
> = {
  yearly: {
    price: "$17.99",
    cadence: "per year",
    badge: "Free trial eligible",
    desc: "Unlock all 14 curated themes, focus stats, custom tags, Auto-Repeat, iCloud Sync, and Apple Health.",
    perk: "48-hour on-device reminder before trial renewal",
  },
  monthly: {
    price: "$2.99",
    cadence: "per month",
    badge: "Monthly",
    desc: "Full Solem Pro access billed monthly through the App Store. Cancel anytime in your Apple Account settings.",
    perk: "Cancel anytime in your Apple Account settings",
  },
  lifetime: {
    price: "$19.99",
    cadence: "one-time",
    badge: "No subscription",
    desc: "Pay once and keep every Solem Pro feature and theme—no renewing subscription required.",
    perk: "Pay once—restore anytime with your Apple Account",
  },
};

export const FAQ_ITEMS = [
  {
    id: "q1",
    question: "Does Solem require an account or upload my focus history?",
    answer:
      "No. You can use Solem without creating an account. Your focus records, tags, and preferences stay on your device and are never uploaded to our servers.",
  },
  {
    id: "q2",
    question: "How does iCloud Drive sync work?",
    answer:
      "With Solem Pro and iCloud Drive enabled on your Apple Account, Solem automatically syncs your completed focus records, tags, and preferences across your iPhone and iPad using your private iCloud storage. An active running timer stays on the device where you started it.",
  },
  {
    id: "q3",
    question: "How does Apple Health integration work?",
    answer:
      "With Solem Pro, if you turn on Apple Health in Sync & Health settings and grant permission, Solem saves completed focus sessions as Mindful Minutes, excluding breaks and pauses. Solem never reads your health data.",
  },
  {
    id: "q4",
    question: "What happens to my tags and history if Solem Pro expires?",
    answer:
      "Your tags and full session history stay safely on your device. You can keep using the focus timer, all 15 built-in soundscapes, Apple Music, the built-in Work, Study, and Reading tags, and Achievements for free. If you resubscribe later, you’ll regain access to focus stats, iCloud Sync, and custom tags.",
  },
  {
    id: "q5",
    question: "How does the 48-hour free trial reminder work?",
    answer:
      "When your App Store free trial starts and notifications are enabled, Solem reads the confirmed trial end date and schedules a local notification on your device 48 hours before renewal.",
  },
  {
    id: "q6",
    question: "Which devices and system features are supported?",
    answer:
      "Solem is built natively for iPhone and iPad in both portrait and landscape, including Home Screen and Lock Screen widgets, Dynamic Island Live Activities, iOS 26 Liquid Glass controls, Dynamic Type, VoiceOver, and Reduce Motion.",
  },
];
