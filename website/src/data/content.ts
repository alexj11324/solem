export interface ThemeItem {
  id: string;
  title: string;
  tier: "Free" | "Pro";
}

export const FEATURED_THEMES: ThemeItem[] = [
  { id: "nocturneGrain", title: "Nocturne Grain", tier: "Free" },
  { id: "curlInk", title: "Curl Ink", tier: "Free" },
  { id: "amberSun", title: "Amber Sun", tier: "Pro" },
  { id: "solarHorizon", title: "Solar Horizon", tier: "Pro" },
  { id: "dusk", title: "Dusk", tier: "Pro" },
  { id: "zenRipple", title: "Zen Ripple", tier: "Pro" },
  { id: "architecturalGlass", title: "Architectural Glass", tier: "Pro" },
  { id: "tidalDots", title: "Tidal Dots", tier: "Pro" },
];

export const EXTRA_THEMES: ThemeItem[] = [
  { id: "auroraSilk", title: "Aurora Silk", tier: "Pro" },
  { id: "warmPrism", title: "Warm Prism", tier: "Pro" },
  { id: "eclipseMist", title: "Eclipse Mist", tier: "Pro" },
  { id: "silkRibbon", title: "Silk Ribbon", tier: "Pro" },
  { id: "breatheHalo", title: "Breathing Halo", tier: "Pro" },
  { id: "brushedTitanium", title: "Brushed Titanium", tier: "Pro" },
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
    desc: "Unlock all 14 living themes, iOS 26 System Alarm, focus stats, custom tags, Auto-Repeat, iCloud Sync, and Apple Health.",
    perk: "48-hour on-device reminder before trial renewal",
  },
  monthly: {
    price: "$2.99",
    cadence: "per month",
    badge: "Monthly",
    desc: "Full Solem Pro access billed every month through the App Store. Cancel anytime in your Apple Account settings.",
    perk: "Cancel anytime in your Apple Account settings",
  },
  lifetime: {
    price: "$19.99",
    cadence: "one-time",
    badge: "No subscription",
    desc: "Pay once and keep all Solem Pro features and themes with no renewing subscription.",
    perk: "Pay once and restore anytime with your Apple Account",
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
      "With Solem Pro and iCloud Drive enabled on your Apple Account, Solem syncs your completed focus records, tags, and preferences across iPhone and iPad using your private iCloud storage. An active running timer stays on the device where you started it.",
  },
  {
    id: "q3",
    question: "How does Apple Health integration work?",
    answer:
      "With Solem Pro, turn on Apple Health under Apple Services in Settings and grant permission to save completed focus sessions as Mindful Minutes, excluding breaks and pauses. Solem never reads your health data.",
  },
  {
    id: "q4",
    question: "What happens to my tags and history if Solem Pro expires?",
    answer:
      "Your tags and full session history stay on your device. You can keep using the focus timer, completion chimes, local notifications, all 15 built-in soundscapes, Apple Music, the built-in Work, Study, and Reading tags, and Achievements for free. Resubscribe later to restore System Alarm, focus stats, iCloud Sync, and custom tags.",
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
      "Solem runs on iPhone and iPad in portrait and landscape, with Home Screen and Lock Screen widgets, Dynamic Island Live Activities, iOS 26 Liquid Glass controls, Dynamic Type, VoiceOver, and Reduce Motion.",
  },
  {
    id: "q7",
    question: "How does Solem alert me in Silent or Focus mode?",
    answer:
      "With Solem Pro on iOS 26 and later, System Alarm rings full-screen through Silent mode and Focus mode when a timer ends. Completion chimes, local timer notifications, optional daily focus reminders, and the 48-hour trial renewal reminder are included free.",
  },
  {
    id: "q8",
    question: "Can I use Solem offline, or listen to Apple Music while focusing?",
    answer:
      "Yes. Solem works offline with all 15 built-in classical, nature, quiet library, and brown-noise soundscapes bundled in the app for free. Apple Music subscribers can also connect their library to play personal playlists or curated focus playlists during sessions.",
  },
  {
    id: "q9",
    question: "How does Solem compare to other iOS Pomodoro and focus timers?",
    answer:
      "Solem is a native iPhone and iPad focus timer with no account wall and no cross-app tracking. Free users get 5 to 180 minute countdowns, unlimited ∞ count-up sessions, 2 living ambient themes, completion chimes, and 15 offline soundscapes. Solem Pro unlocks all 14 living ambient themes, iOS 26 System Alarm for Silent and Focus mode, Auto-Repeat cycles, focus stats, private iCloud Drive sync, and Apple Health Mindful Minutes, available as Monthly, Yearly, or one-time Lifetime plans.",
  },
];
