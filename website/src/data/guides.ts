import { localizedGuidePath, type Locale } from "./locale.ts";
// Reviewed original editorial guides; no web timer or request-time generation.
export interface Guide {
  slug: string;
  locale?: Locale;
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
      { heading: "Set up a session before you disconnect", paragraphs: ["Download and open Solem on your device first. If you prefer Pomodoro intervals, pick 25 minutes and give yourself a short break when the timer ends. Solem also lets you choose other durations when a task calls for them."], steps: ["Tap the timer and select a duration between 5 and 180 minutes, or choose ∞ to count up.", "Pick a built-in soundscape in the app, such as rain or brown noise, or work in silence.", "Choose the Work, Study, or Reading tag if desired, then tap Play."] },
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
  {
    slug: "pomodoro-timer-25-5-vs-50-10",
    title: "25/5 vs 50/10 Pomodoro Timer on iPhone | Solem",
    h1: "25/5 vs 50/10: choose your Pomodoro rhythm",
    description: "Compare 25-minute and 50-minute study blocks, plan your breaks and set either routine in Solem for iPhone and iPad.",
    lead: "A 25/5 Pomodoro means 25 minutes of work and five minutes of rest. A 50/10 routine doubles both. In Solem for iPhone and iPad, you can set either countdown for free and choose the break durations that fit your schedule.",
    published: "2027-01-02",
    lastModified: "2027-01-02",
    sections: [
      { heading: "Compare a two-hour study block", paragraphs: ["Four 25/5 rounds occupy 120 minutes: 100 minutes of focus and 20 minutes of breaks. Two 50/10 rounds give you the same totals with fewer interruptions. These examples count the final short break and exclude any longer break. If you stop after the final focus period, subtract that final break.", "Try 25/5 when you want frequent checkpoints for problem sets or exam revision. Choose 50/10 when one chapter or a writing task needs a longer stretch. Neither schedule guarantees better results. Adjust the length if you find yourself waiting for the timer instead of working."] },
      { heading: "Set your focus and break lengths", paragraphs: ["You can change the duration of a timed session from 5 to 180 minutes. Solem also lets you set short breaks from 1 to 60 minutes, long breaks from 1 to 120 minutes and a cycle of 1 to 12 focus sessions."], steps: ["In Solem Settings, under Pomodoro, open Focus Session. Choose 25 minutes or use the stepper to reach 50 minutes, then tap Done.", "Set Short Break to 5 or 10 minutes. Choose Pomodoro Cycle and Long Break to decide when you want a longer rest. The default is four sessions before a 15-minute long break.", "Return to the timer, select a tag if desired and tap Play. With the free app, start the suggested break when you finish a focus session and start the next focus block when ready."] },
      { heading: "Repeat a cycle without tapping", paragraphs: ["Solem Pro includes Auto-Repeat for timed focus sessions. In Settings, turn it on under Pomodoro to start breaks and the following focus sessions without tapping at each change. The long break replaces the short break at your chosen cycle boundary, so account for that when planning your total time.", "For open-ended reading, choose the unlimited timer instead. It counts up until you finish; Auto-Repeat does not run in this mode."] },
    ],
    references: [{ label: "Solem on the App Store", url: "https://apps.apple.com/us/app/solem-focus-pomodoro-timer/id6846309214" }, { label: "Solem free and Pro features", url: "/#pricing" }],
  },
] as const satisfies readonly Guide[];

export type GuideSlug = typeof GUIDES[number]["slug"];
export const ZH_GUIDES = [
  {
    locale: "zh-Hant", slug: "offline-pomodoro-timer",
    title: "離線番茄鐘：iPhone、iPad 不用登入也能專注｜Solem",
    h1: "如何在 iPhone 和 iPad 離線使用番茄鐘？",
    description: "Solem 免費提供離線 5 至 180 分鐘倒數、正計時與 15 種內建聲景。不用註冊，了解哪些功能需要網路，以及如何在通勤或圖書館開始專注。",
    lead: "在圖書館、通勤途中或飛機上，不一定有穩定的網路。安裝 Solem 後，不用註冊帳號就能在 iPhone 或 iPad 進行番茄鐘倒數、開啟不限時正計時，或播放 15 種免費內建聲景。",
    published:"2026-12-31",lastModified:"2026-12-31",
    sections:[
      {heading:"出門前先準備一個番茄鐘",paragraphs:["先下載並開啟 Solem。若習慣番茄工作法，可先設定 25 分鐘、完成後安排短休息；讀書、寫報告或閱讀也可以依實際需要改變長度。"],steps:["點一下計時器，以刻度尺選擇 5 至 180 分鐘；想不限時閱讀時，可選 ∞ 正計時。","選擇內建雨聲、棕噪音或鋼琴曲，也可以保持安靜。","如有需要，先選工作、學習或閱讀標籤，再點播放開始計時。"]},
      {heading:"沒網路還能使用哪些功能？",paragraphs:["計時器、內建聲景及完成的專注紀錄都可在裝置上運作。免費版也提供完成提示音、本機通知與小工具。通知能否響起仍取決於裝置的音量、通知及專注模式設定。","Solem Pro 用戶可在連線時使用私人 iCloud Drive 同步已完成的紀錄、標籤和偏好設定；正在進行的計時留在開始計時的裝置，不會即時移到另一台裝置。"]},
      {heading:"哪些功能仍然需要網路？",paragraphs:["下載 App、驗證或回復購買、更新可下載的內容和 iCloud 同步都需要網路。Apple Music 串流也需要有效訂閱與網路；若想在離線時穩定播放，請選 App 內建的聲景。","出發前可短暫關閉 Wi-Fi 和行動數據，試一次五分鐘倒數，確認音量與通知設定。離線計時可用不代表 App 永遠不會連線。"]}
    ],
    references:[{label:"Apple：在 iPhone 或 iPad 使用飛航模式",url:"https://support.apple.com/zh-tw/108785"},{label:"Apple：在 iPhone 上離線聆聽音樂",url:"https://support.apple.com/zh-tw/guide/iphone/iph0cff2d191/ios"},{label:"Solem 隱私權政策（英文）",url:"/privacy/"}]
  },
  {
    locale:"zh-Hant",slug:"pomodoro-timer-widgets",
    title:"iPhone 番茄鐘小工具、鎖定畫面及動態島｜Solem",
    h1:"將 Solem 番茄鐘加入 iPhone 和 iPad 小工具",
    description:"免費加入 Solem 計時器小工具，在主畫面、鎖定畫面快速開始或查看專注計時；相容 iPhone 型號支援動態島即時動態。",
    lead:"準備讀書時，不必先翻找 App。Solem 提供免費的主畫面與鎖定畫面小工具，可快速開啟計時或查看目前進度。計時開始後，支援的裝置還可透過鎖定畫面的即時動態，以及相容 iPhone 的動態島查看時間。",
    published:"2026-12-31",lastModified:"2026-12-31",
    sections:[
      {heading:"在主畫面加入 Solem 計時器小工具",paragraphs:["先安裝並開啟 Solem 一次，再將小工具放在常用筆記或閱讀 App 旁；鎖定畫面的小工具適合只需要簡短查看資訊時。"],steps:["按住主畫面空白處，進入編輯模式並開啟小工具選單，搜尋「Solem 計時器」。","選擇裝置支援的尺寸，加入小工具後拖到方便開始專注的位置。","若要使用鎖定畫面小工具，按住鎖定畫面，點一下「自訂」，在有空間的小工具區域加入 Solem 計時器。"]},
      {heading:"計時開始後，用即時動態查看進度",paragraphs:["在 Solem 開始一個 5 至 180 分鐘倒數。計時期間，相容系統可在鎖定畫面顯示即時動態。具動態島的 iPhone 也能在動態島查看進度；沒有動態島的 iPhone 和 iPad 可使用裝置支援的小工具與鎖定畫面功能。","小工具和即時動態各有用途：開始讀書前用小工具快速開啟計時，開始後用即時動態查看剩餘時間。即使 Solem Pro 開啟 iCloud 同步，進行中的計時仍留在原裝置。"]},
      {heading:"找不到小工具或即時動態怎麼辦？",paragraphs:["先打開 Solem 並開始一次計時，再查看小工具選單。確認裝置設定中已允許 Solem 的即時動態。可顯示的尺寸、鎖定畫面和動態島功能取決於裝置型號與系統設定。","小工具是查看計時的入口，並不等於鬧鐘權限。若需要聲音提醒，請確認 Solem 和 iOS 的通知、音量與系統級鬧鐘提醒設定；系統級鬧鐘提醒僅限 iOS 26 或更新版本的 Solem Pro 用戶，且須啟用並授權。"]}
    ],
    references:[{label:"Apple：如何在 iPhone 上加入和編輯小工具",url:"https://support.apple.com/zh-tw/118610"},{label:"Apple：從鎖定畫面取用功能",url:"https://support.apple.com/zh-tw/guide/iphone/iphcd5c65ccf/ios"},{label:"Solem 計時與通知支援（英文）",url:"/support/#timer-notifications"}]
  },
  {
    locale:"zh-Hant",slug:"pomodoro-timer-silent-mode",
    title:"iPhone 番茄鐘靜音時沒響？專注模式與鬧鐘設定｜Solem",
    h1:"iPhone 開啟靜音或專注模式，番茄鐘怎麼響？",
    description:"Solem 免費提供計時完成提示音和本機通知。了解 iPhone 靜音與專注模式的差異，以及 iOS 26 以上 Solem Pro 系統級鬧鐘提醒的設定和授權。",
    lead:"讀書時開啟 iPhone 的靜音或專注模式，可能錯過番茄鐘結束的提醒。Solem 的免費完成提示音和本機通知會受到裝置設定影響。若希望靜音時也能聽見倒數結束，iOS 26 或更新版本的 Solem Pro 提供系統級鬧鐘提醒，須先啟用並授權。",
    published:"2027-01-01",lastModified:"2027-01-01",
    sections:[
      {heading:"先確認免費的計時提醒",paragraphs:["靜音模式會影響一般通知的聲音；專注模式可限制哪些 App 的通知能送達。即使允許 Solem 通知，也不代表靜音時一定會響。若剛好正在圖書館讀書，可依當下是否方便出聲來選擇提醒方式。"],steps:["開啟 iPhone 的「設定」，找到 Solem 的通知設定，確認已允許通知。","在 Solem 的設定中，開啟「聲音與觸感」，檢查計時完成提示音。","前往 iPhone 的「設定」→「專注模式」，檢查目前使用的模式是否允許 Solem 通知。使用平常的音量和模式試一次短倒數。"]},
      {heading:"靜音時想聽見倒數結束：設定系統級鬧鐘提醒",paragraphs:["iOS 26 或更新版本的 Solem Pro 提供系統級鬧鐘提醒。倒數結束時可顯示全螢幕系統鬧鐘，設計上可在靜音與專注模式下響鈴。這項功能不包含在免費版，且需要裝置支援和你的授權。"],steps:["開啟 Solem 的設定，找到「系統級鬧鐘提醒」。若已訂閱或購買 Solem Pro，可開啟這項功能。","當 iOS 詢問鬧鐘權限時，選擇允許。先前若曾拒絕，請到裝置設定中允許 Solem 使用鬧鐘，再回 App 開啟。","保持平常使用的靜音或專注模式，設定一次短倒數，確認提醒符合需要後再開始較長的專注時段。"]},
      {heading:"選擇適合讀書環境的提醒",paragraphs:["若使用較舊的支援系統版本，或尚未授權系統鬧鐘，Solem 仍可使用一般完成提示音和本機通知；是否實際響起取決於裝置設定。想讓專注模式管理打擾時，可保留一般通知；需要更明確的結束提醒時，再選擇 Pro 的系統鬧鐘。","手機關機等情況無法保證收到提醒。如果設定後仍未收到通知，請參考下方 Solem 支援說明。"]}
    ],
    references:[{label:"Apple：允許或靜音專注模式的通知",url:"https://support.apple.com/zh-tw/guide/iphone/iph21d43af5b/ios"},{label:"Apple：調整 iPhone 的音量與靜音模式",url:"https://support.apple.com/zh-tw/guide/iphone/iph81c7fd7d1/ios"},{label:"Solem 計時與通知支援（英文）",url:"/support/#timer-notifications"},{label:"Solem Pro 功能",url:"/zh-Hant/#pricing"}]
  },
  {
    locale: "zh-Hant", slug: "pomodoro-timer-25-5-vs-50-10",
    title: "番茄鐘 25/5 還是 50/10？iPhone 讀書計時設定｜Solem",
    h1: "番茄鐘 25 分鐘還是 50 分鐘？選擇讀書節奏",
    description: "比較 25 分鐘專注、5 分鐘休息與 50 分鐘專注、10 分鐘休息的讀書安排，了解 Solem 在 iPhone 和 iPad 的自訂番茄鐘設定。",
    lead: "25/5 番茄鐘是一段 25 分鐘專注加 5 分鐘休息，50/10 則將兩段時間都拉長一倍。在 iPhone 或 iPad 上，Solem 免費提供這兩種長度的倒數，也可以依照自己的行程調整休息時間。",
    published: "2027-01-02",
    lastModified: "2027-01-02",
    sections: [
      { heading: "兩小時讀書時間，怎麼分配？", paragraphs: ["四輪 25/5 共 120 分鐘，其中專注 100 分鐘、休息 20 分鐘。兩輪 50/10 的專注與休息總時間相同，但切換次數較少。這個例子含最後一次短暫休息，尚未計入長休息。如果最後一段專注結束就收工，可以扣掉最後一次休息。", "複習考試或分批解題時，可以先試 25/5。閱讀整個章節、寫報告時，若希望減少中途切換，可試 50/10。兩種安排都不保證提升效率；若常在等時間結束而不是繼續工作，就調整時長。"] },
      { heading: "自訂番茄鐘與休息時長", paragraphs: ["Solem 可將專注倒數設為 5 至 180 分鐘、短暫休息設為 1 至 60 分鐘、長休息設為 1 至 120 分鐘，並指定每完成 1 至 12 次專注後進行一次長休息。"], steps: ["開啟 Solem 的「設定」，在「番茄鐘」中點選「番茄鐘時長」。選 25 分鐘，或用加減按鈕調到 50 分鐘，再點「完成」。", "將「短暫休息」設為 5 或 10 分鐘。在「番茄鐘循環」和「長休息」設定長休息的頻率及時長；預設為每完成四次專注後休息 15 分鐘。", "回到計時畫面，需要的話先選標籤，再點播放。免費版完成專注後可手動開始建議的休息，準備好了再開始下一段專注。"] },
      { heading: "不用每次都按開始：設定自動循環", paragraphs: ["Solem Pro 支援倒數專注的「自動循環」，可到「設定」的「番茄鐘」內開啟，每段專注和休息結束後便會接續計時。達到設定的循環次數時，長休息會取代短暫休息；規劃總時間時請把這段時間算進去。", "若想不限時閱讀，可改用不限時正計時，直到自己按下完成為止。這個模式不會執行自動循環。"] },
    ],
    references: [{ label: "Solem App Store 台灣頁面", url: "https://apps.apple.com/tw/app/id6846309214" }, { label: "Solem 免費版與 Pro 功能", url: "/zh-Hant/#pricing" }],
  },
] as const satisfies readonly Guide[];
export const guidesForLocale = (locale: Locale): readonly Guide[] => locale === "en" ? GUIDES : ZH_GUIDES;
export const guidePath = (slug: string, locale: Locale = "en") => localizedGuidePath(slug, locale);
export function findGuide(path: string): Guide | undefined {
  return [...GUIDES,...ZH_GUIDES].find(guide => guidePath(guide.slug, "locale" in guide ? guide.locale : "en") === path);
}
