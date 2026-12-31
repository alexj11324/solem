// Reviewed original editorial guides; no web timer or request-time generation.
export interface Guide {
  slug: string;
  title: string;
  h1: string;
  description: string;
  lead: string;
  published: string;
  lastModified: string;
  sections: readonly { heading: string; paragraphs: readonly string[]; steps?: readonly string[] }[];
  references: readonly { label: string; url: string }[];
}

export const GUIDES = [
  {
    slug: "offline-pomodoro-timer",
    title: "Offline Pomodoro Timer for iPhone & iPad | Solem",
    h1: "Use a Pomodoro timer offline on iPhone and iPad",
    description: "Start a 5–180 minute focus session without internet or a Solem account. Learn which timer, soundscape and sync features work offline.",
    lead: "Solem is a native focus timer for iPhone and iPad. After installation, you can run countdowns or open-ended sessions without an internet connection or a Solem account. All 15 built-in soundscapes are free, so you can keep your reading or study routine on a flight or in a room without Wi-Fi.",
    published: "2026-12-31",
    lastModified: "2026-12-31",
    sections: [
      { heading: "Set up a session before you disconnect", paragraphs: ["Download and open Solem on your device first. If you prefer Pomodoro intervals, pick 25 minutes and give yourself a short break when the timer ends. Solem also lets you choose other durations when a task calls for them."], steps: ["Tap the timer and select a duration between 5 and 180 minutes, or choose ∞ to count up.", "Pick a built-in soundscape in the app, such as rain or brown noise, or work in silence.", "Tap Play. Use the Work, Study, or Reading tag to keep track of the session."] },
      { heading: "What works without a connection?", paragraphs: ["The countdown, count-up timer, built-in soundscapes and local session history work on your device. The free app includes local completion chimes, notifications and widgets. Notification settings and your device's sound mode still determine how alerts reach you.", "A completed session can stay on your device. Solem Pro adds private iCloud Drive sync for history, tags and settings when a connection is available. A running timer stays on the device where it started."] },
      { heading: "What needs internet access?", paragraphs: ["Downloading the app, checking or restoring purchases, refreshing downloadable content, and syncing through iCloud require a connection. Apple Music streaming needs an active subscription and network access; choose a bundled soundscape for a predictable offline session. An offline timer does not mean the app never connects to the internet.", "If you are preparing for travel, open Solem before leaving, choose a built-in sound and test a short countdown while Wi-Fi and mobile data are off. This lets you check your notification and sound settings before an important session."] },
    ],
    references: [{ label: "Apple: use Airplane Mode on iPhone and iPad", url: "https://support.apple.com/en-ie/108785" }, { label: "Apple: listen to music offline on iPhone", url: "https://support.apple.com/en-euro/guide/iphone/iph0cff2d191/ios" }, { label: "Solem privacy policy", url: "/privacy/" }],
  },
  {
    slug: "pomodoro-timer-widgets",
    title: "Pomodoro Timer Widgets for iPhone & iPad | Solem",
    h1: "A Pomodoro timer on your Home Screen and Lock Screen",
    description: "Add the free Solem Timer widget on iPhone or iPad and follow active sessions through Live Activities and compatible iPhone Dynamic Island.",
    lead: "Solem includes free Home Screen and Lock Screen timer widgets for iPhone and iPad. A widget gives you quick access to a session or a glance at your current timer. A Live Activity shows an active session on the Lock Screen and on the Dynamic Island of compatible iPhone models.",
    published: "2026-12-31",
    lastModified: "2026-12-31",
    sections: [
      { heading: "Add the Solem Timer widget", paragraphs: ["Install and open Solem once so the app is available in your widget gallery. A Home Screen widget works well beside a reading app or notes; a Lock Screen widget takes less space."], steps: ["On your Home Screen, touch and hold an empty area until editing controls appear. Open the widget gallery, then search for Solem Timer.", "Choose an available widget size and add it. Place it where you can reach it before you start studying.", "On the Lock Screen, touch and hold the wallpaper, choose Customize, then add Solem Timer in the widget area if space is available."] },
      { heading: "Follow an active session", paragraphs: ["Start a 5–180 minute countdown in Solem. Live Activities display the timer on supported system surfaces while a session runs. If your iPhone has a Dynamic Island, you can see an active timer there without reopening Solem. An iPad or an iPhone without Dynamic Island uses its available widget and Lock Screen surfaces instead.", "The widget and Live Activity have separate jobs. Keep a widget for quick access before a study block; use the Live Activity to check progress after the block starts. The timer runs on the device that started it, even if you use iCloud sync with Solem Pro."] },
      { heading: "If the widget or Live Activity is missing", paragraphs: ["Open Solem and start a session in the app, then check the widget gallery again. Check that Live Activities are enabled for Solem in your device Settings. Lock Screen visibility and available widget sizes depend on your device and system settings.", "A widget is a visual timer surface, not an alarm permission. If you also need sound when a session ends, see the timer alert guide and check your notification or alarm settings."] },
    ],
    references: [{ label: "Apple: add and edit widgets on iPhone", url: "https://support.apple.com/en-gb/118610" }, { label: "Apple: Lock Screen features and Live Activities", url: "https://support.apple.com/guide/iphone/access-features-from-the-lock-screen-iphcd5c65ccf/ios" }, { label: "Solem support", url: "/support/#timer-notifications" }],
  },
  {
    slug: "pomodoro-timer-silent-mode",
    title: "Pomodoro Timer in Silent or Focus Mode | Solem",
    h1: "Hear a Pomodoro timer when your iPhone is on Silent",
    description: "Understand free timer notifications, Focus settings, and Solem Pro System Alarm on iOS 26+ so you can choose the right completion alert.",
    lead: "Solem includes free completion chimes and local timer notifications, but Silent mode or a Focus can suppress ordinary alerts. On iOS 26 or later, Solem Pro offers System Alarm, which rings through Silent and Focus mode when enabled and authorized. Choose the alert that matches your device and routine.",
    published: "2026-12-31",
    lastModified: "2026-12-31",
    sections: [
      { heading: "Check ordinary timer alerts first", paragraphs: ["Free alerts are useful when phone notifications and sound are available. If you miss the end of a focus block, check these settings before relying on a timer in a quiet room or during a meeting."], steps: ["Open your device Settings, find Notifications for Solem and turn on Allow Notifications if you want timer alerts.", "Inside Solem, check Sound & Haptics for completion sounds.", "If you use an iOS Focus, open Settings → Focus and review which apps may send notifications. Run a short test countdown using your usual volume and Focus settings."] },
      { heading: "Use System Alarm for a stronger end signal", paragraphs: ["With Solem Pro on iOS 26 or later, System Alarm provides a full-screen system alarm when a timed session ends. It is designed to ring through Silent mode and Focus mode. The feature requires the supported system version and your authorization."], steps: ["Open Solem Settings, find System Alarm, and turn it on if you have Solem Pro.", "Allow alarm access when iOS asks. If you denied it, allow Alarms for Solem in device Settings before turning the feature on again.", "Start a short countdown with the device in your usual Silent or Focus mode and verify the result before a longer work session."] },
      { heading: "Choose the alert for your environment", paragraphs: ["On older supported OS versions, Solem uses its ordinary completion sounds and local notifications. System Alarm is not included in the free plan. Use ordinary notifications when you want system Focus rules to control interruptions; use the Pro alarm when you want a stronger end signal and your environment permits it.", "If an alert still does not arrive, check Solem Support for setup help. A timer cannot promise an alert under every device condition, such as a powered-off phone."] },
    ],
    references: [{ label: "Apple: allow or silence notifications for a Focus", url: "https://support.apple.com/en-mt/guide/iphone/iph21d43af5b/ios" }, { label: "Solem timer and notification support", url: "/support/#timer-notifications" }, { label: "Solem Pro features", url: "/#pricing" }],
  },
] as const satisfies readonly Guide[];

export type GuideSlug = typeof GUIDES[number]["slug"];
export const guidePath = (slug: GuideSlug) => `/${slug}/`;
export function findGuide(path: string): Guide | undefined {
  return GUIDES.find(guide => guidePath(guide.slug) === path);
}
