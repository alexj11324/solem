import * as React from "react";
import { guidesForLocale, guidePath } from "@/data/guides";
import { type Locale, translate } from "@/data/locale";
import { localizedContent } from "@/data/home-zh-Hant";
import {
  Accessibility,
  ArrowUpRight,
  Bell,
  Check,
  ChevronDown,
  ChevronUp,
  Cloud,
  Heart,
  Play,
  Repeat,
  Smartphone,
} from "lucide-react";
import { APP_STORE_URL, SiteFooter, SiteHeader } from "@/components/site-chrome";
import {
  Accordion,
  AccordionContent,
  AccordionItem,
  AccordionTrigger,
} from "@/components/ui/accordion";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import {
  Card,
  CardContent,
  CardDescription,
  CardFooter,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { Separator } from "@/components/ui/separator";
import { Tabs, TabsList, TabsTrigger } from "@/components/ui/tabs";
import {
  type BillingCycle,
  type ThemeItem,
} from "@/data/content";

const DETAILS = [
  {
    icon: Smartphone,
    title: "Native iPhone and iPad app",
    body: "Runs in portrait and landscape on iPhone and iPad with iOS 26 Liquid Glass controls.",
  },
  {
    icon: Cloud,
    title: "Private iCloud Sync",
    body: "With Solem Pro, your focus history, tags, and settings sync across iPhone and iPad through your private iCloud Drive.",
  },
  {
    icon: Heart,
    title: "Apple Health Mindful Minutes",
    body: "With Solem Pro, save completed focus time to Apple Health, excluding breaks and pauses. Solem never reads your health data.",
  },
  {
    icon: Repeat,
    title: "Breaks and Auto-Repeat",
    body: "Pair countdown sessions with scheduled breaks, or unlock Auto-Repeat cycles with Solem Pro for back-to-back study or work blocks.",
  },
  {
    icon: Accessibility,
    title: "Accessible by design",
    body: "Supports Dynamic Type, VoiceOver, and Reduce Motion across timer controls, stats, and achievements.",
  },
  {
    icon: Bell,
    title: "Alerts and reminders",
    body: "Completion chimes, local timer notifications, daily focus reminders, and a 48-hour trial reminder come free. Solem Pro adds iOS 26 System Alarm to ring through Silent and Focus mode.",
  },
];

const FREE_PERKS = [
  "Countdown (5–180 min) and unlimited ∞ count-up",
  "2 live ambient themes (Nocturne Grain & Curl Ink)",
  "All 15 built-in classical and ambient soundscapes",
  "Apple Music playlist playback during focus sessions",
  "Work, Study, and Reading tags plus all 13 achievements",
  "Home & Lock Screen widgets and Dynamic Island Live Activities",
];

function ThemeTile({ theme, locale }: { theme: ThemeItem; locale: Locale }) {
  const t = (en: string, zh: string) => translate(locale,en,zh);
  return (
    <div className="group space-y-2.5">
      <div className="aspect-[4/3] overflow-hidden rounded-2xl bg-zinc-900 ring-1 ring-white/10">
        <img
          src={`/media/themes/${theme.id}.webp`}
          width={560}
          height={747}
          loading="lazy"
          decoding="async"
          alt={`${theme.title}${t(" living ambient theme","動態光影主題")}`}
          className="size-full object-cover transition-transform duration-300 group-hover:scale-[1.03]"
        />
      </div>
      <div className="flex items-center justify-between gap-2 px-0.5">
        <span className="min-w-0 text-sm font-medium wrap-anywhere text-zinc-100">
          {theme.title}
        </span>
        {theme.tier === "Free" ? (
          <Badge className="bg-white px-2 py-0 text-[11px] font-medium text-black hover:bg-white">
            {t("Free", "免費")}
          </Badge>
        ) : (
          <span className="text-xs text-zinc-500">Pro</span>
        )}
      </div>
    </div>
  );
}

function AppScreen({ name, alt, className, eager = false }: {
  name: string;
  alt: string;
  className: string;
  eager?: boolean;
}) {
  return (
    <div className={`solem-device ${className}`}>
      <div className="solem-device-screen">
        <img
          src={`/media/screenshots/${name}.webp`}
          width={660}
          height={1434}
          alt={alt}
          loading={eager ? "eager" : "lazy"}
          decoding={eager ? "sync" : "async"}
        />
      </div>
      <img
        src="/media/iphone-bezel.webp"
        width={800}
        height={1655}
        alt=""
        aria-hidden="true"
        loading={eager ? "eager" : "lazy"}
        decoding={eager ? "sync" : "async"}
        className="solem-device-bezel"
      />
    </div>
  );
}

export function HomePage({ locale = "en" }: { locale?: Locale }) {
  const t = (en: string, zh: string) => translate(locale,en,zh);
  const content = localizedContent(locale);
  const [showAllThemes, setShowAllThemes] = React.useState(false);
  const [billing, setBilling] = React.useState<BillingCycle>("yearly");
  const [isVideoPlaying, setIsVideoPlaying] = React.useState(false);
  const [videoError, setVideoError] = React.useState(false);
  const videoRef = React.useRef<HTMLVideoElement | null>(null);

  const visibleThemes = showAllThemes
    ? [...content.featured, ...content.extra]
    : content.featured;

  const plan = content.plans[billing];

  const handlePlayFilm = () => {
    const video = videoRef.current;
    if (!video) return;
    setVideoError(false);
    video.muted = false;
    video.volume = 1;
    setIsVideoPlaying(true);
    const playPromise = video.play();
    if (playPromise && typeof playPromise.catch === "function") {
      playPromise.catch(() => {
        setVideoError(true);
      });
    }
  };

  return (
    <div className="min-h-screen bg-white text-foreground">
      <SiteHeader current="home" locale={locale} />

      <main id="main" tabIndex={-1}>
        <section className="mx-auto max-w-6xl px-5 pt-12 pb-10 text-center sm:pt-14 lg:px-8">
          <h1 className="text-balance text-[clamp(1.75rem,9vw,4.25rem)] leading-[1.05] font-semibold tracking-[-0.055em]">
            {t("Make time for focus.", "Solem，極簡番茄鐘與專注計時器。")}
          </h1>
          <p className="mx-auto mt-4 max-w-xl text-base leading-relaxed text-balance text-muted-foreground sm:text-lg">
            {t("A quiet Pomodoro and focus timer for iPhone and iPad. Living ambient themes, 15 offline soundscapes, and Apple Music, with no account required.", "為 iPhone 與 iPad 設計的番茄鐘。讀書或工作時，搭配動態光影主題與 15 種可離線播放的聲景，也能選擇 Apple Music。免費使用，不必註冊。")}
          </p>
          <div className="mt-6 flex flex-wrap items-center justify-center gap-x-6 gap-y-4">
            <a href={APP_STORE_URL} className="rounded-lg focus-visible:outline-2 focus-visible:outline-offset-4">
              {locale === "zh-Hant" ? <span className="inline-flex min-h-12 items-center rounded-lg bg-black px-5 text-sm font-semibold text-white">在 App Store 免費下載</span> : <img
                src="/media/download-on-the-app-store.svg"
                width={144}
                height={48}
                alt={t("Download on the App Store", "在 App Store 免費下載")}
                className="h-12 w-auto"
              />}
            </a>
            <a href="#film" className="inline-flex min-h-11 items-center gap-2 text-sm font-medium hover:underline">
              <Play className="size-4 fill-current" />
              {t("Watch film", "觀看影片")}
              <span className="hidden text-xs text-muted-foreground tabular-nums min-[350px]:inline">0:24</span>
            </a>
          </div>

          <div className="mx-auto mt-11 flex max-w-[790px] items-center justify-center gap-[5%]">
            <AppScreen
              name="solar-horizon"
              alt={t("45-minute timer with the Solar Horizon theme", "日出地平線主題的 45 分鐘計時器")}
              className="hidden w-[28%] sm:block"
            />
            <AppScreen
              name="amber-sun"
              alt={t("Solem set to 25 minutes with the Amber Sun theme", "琥珀暖陽主題的 25 分鐘番茄鐘")}
              className="w-[min(70%,244px)] sm:w-[33%]"
              eager
            />
            <AppScreen
              name="dusk"
              alt={t("Open-ended timer with the Dusk theme", "暮色主題的不限時正計時")}
              className="hidden w-[28%] sm:block"
            />
          </div>
          {locale === "zh-Hant" && <p className="mt-3 text-xs text-muted-foreground">畫面為既有英文版 App 截圖；App 支援繁體中文。</p>}
        </section>

        <section id="features" className="scroll-mt-14 bg-white py-16 sm:py-24">
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <h2 className="text-balance text-3xl font-semibold tracking-[-0.03em] sm:text-4xl">
              {t("A closer look at Solem.", "專注時，你需要的幾樣工具。")}
            </h2>
            <div className="mt-9 grid grid-cols-1 gap-6 lg:grid-cols-12">
              <div className="flex flex-col overflow-hidden rounded-3xl bg-[#f5f5f7] p-7 sm:p-9 lg:col-span-7">
                <h3 className="text-2xl font-semibold tracking-[-0.02em]">
                  {t("Set a time limit. Or don’t.", "25 分鐘，或照自己的步調。")}
                </h3>
                <p className="mt-2 max-w-md text-sm leading-relaxed text-muted-foreground">
                  {t("Slide the ruler to choose 5 to 180 minutes. For an open-ended session, slide to ∞ and stop when you’re done.", "滑動刻度尺設定 5 至 180 分鐘倒數。如想繼續讀書或工作，可選擇 ∞ 正計時，完成後再自行停止。")}
                </p>
                <div className="my-auto flex items-center justify-center gap-[8%] pt-9">
                  <AppScreen name="duration" alt={t("Solem’s duration ruler set to 25 minutes", "設定 25 分鐘的計時刻度尺")} className="w-[44%] max-w-[190px]" />
                  <AppScreen name="unlimited" alt={t("Open-ended timer with the Aurora Silk theme", "極光絲綢主題的正計時畫面")} className="w-[44%] max-w-[190px]" />
                </div>
              </div>

              <div className="dark flex flex-col overflow-hidden rounded-3xl bg-black px-7 py-8 text-white sm:px-9 sm:py-10 lg:col-span-5">
                <div>
                  <h3 className="text-2xl font-semibold tracking-[-0.02em] text-white">
                    {t("Your timer at a glance.", "不用打開 App 就能查看計時。")}
                  </h3>
                  <p className="mt-2 text-sm leading-relaxed text-zinc-400">
                    {t("Live Activities carry your countdown to the Lock Screen and Dynamic Island, paired with Home Screen and Lock Screen widgets.", "透過即時動態，在鎖定畫面及支援動態島的 iPhone 上查看剩餘時間。主畫面與鎖定畫面小工具免費提供。")}
                  </p>
                </div>
                <div className="mt-auto flex flex-col justify-center gap-6 pt-10">
                  <div className="space-y-2.5">
                    <p className="text-xs font-medium text-zinc-500">
                      {t("Dynamic Island", "動態島")}
                    </p>
                    <img
                      src="/media/live-island.webp"
                      width={960}
                      height={288}
                      loading="lazy"
                      decoding="async"
                      alt={t("Solem Live Activity in Dynamic Island", "動態島中的 Solem 即時動態")}
                      className="h-auto w-full rounded-2xl"
                    />
                  </div>
                  <div className="space-y-2.5">
                    <p className="text-xs font-medium text-zinc-500">
                      {t("Lock Screen", "鎖定畫面")}
                    </p>
                    <img
                      src="/media/live-lock.webp"
                      width={960}
                      height={293}
                      loading="lazy"
                      decoding="async"
                      alt={t("Solem Live Activity on iOS Lock Screen", "iOS 鎖定畫面的 Solem 即時動態")}
                      className="h-auto w-full rounded-2xl"
                    />
                  </div>
                </div>
              </div>

              <div className="flex flex-col overflow-hidden rounded-3xl bg-[#f5f5f7] p-7 sm:p-9 lg:col-span-5">
                <h3 className="text-2xl font-semibold tracking-[-0.02em]">
                  {t("See where your time goes.", "了解時間花在哪裡。")}
                </h3>
                <p className="mt-2 text-sm leading-relaxed text-muted-foreground">
                  {t("Compare weeks, see time by tag, and find your most focused hours with Solem Pro.", "Solem Pro 可查看每週專注時數、標籤分類和最常專注的時段。")}
                </p>
                <AppScreen
                  name="weekly-stats"
                  alt={t("Solem Pro weekly chart with sample time split between Work, Study, and Reading", "Solem Pro 每週統計範例，依工作、學習、閱讀分類")}
                  className="mx-auto mt-9 w-[68%] max-w-[218px]"
                />
              </div>

              <div className="flex flex-col overflow-hidden rounded-3xl bg-[#eef3ef] p-7 sm:p-9 lg:col-span-7">
                <h3 className="text-2xl font-semibold tracking-[-0.02em]">
                  {t("Piano, rain, or your playlist.", "鋼琴、雨聲，或自己的播放清單。")}
                </h3>
                <p className="mt-2 max-w-md text-sm leading-relaxed text-muted-foreground">
                  {t("Choose from 15 built-in soundscapes or play a playlist from your Apple Music library.", "15 種內建聲景可免費離線播放。Apple Music 訂閱者也可以播放自己的播放清單。")}
                </p>
                <div className="my-auto flex items-center justify-center gap-[8%] pt-9">
                  <AppScreen name="classical" alt={t("Classical soundscapes with Clair de Lune selected", "古典聲景畫面，已選取月光曲")} className="w-[44%] max-w-[210px]" />
                  <AppScreen name="nature" alt={t("Nature soundscapes including light rain, ocean waves, and forest wind", "細雨、海浪及森林風聲等自然聲景")} className="w-[44%] max-w-[210px]" />
                </div>
              </div>
            </div>
          </div>
        </section>

        <section className="dark bg-black py-24 text-white sm:py-28">
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            {/* Chroma Film */}
            <div id="film" className="scroll-mt-20">
              <div className="max-w-2xl">
                <p className="text-sm font-medium text-zinc-400">
                  Solem Chroma · 0:24
                </p>
                <h2 className="mt-2 text-balance text-3xl font-semibold tracking-[-0.03em] text-white sm:text-4xl">
                  {t("Watch light move in real time.", "看看光影如何隨時間流動。")}
                </h2>
                <p className="mt-3 text-base leading-relaxed text-zinc-400">
                  {t("See how light, color, and texture shift as the timer runs.", "計時時，光線、色彩和紋理會逐漸變化。")}
                </p>
              </div>

              <div className="relative mt-8 aspect-video overflow-hidden rounded-2xl bg-zinc-950 ring-1 ring-white/10">
                <video
                  ref={videoRef}
                  className="size-full object-cover"
                  poster="/media/poster.jpg"
                  playsInline
                  preload="metadata"
                  controls={isVideoPlaying || videoError}
                  onPlay={() => setIsVideoPlaying(true)}
                  onEnded={() => setIsVideoPlaying(false)}
                  onError={() => setVideoError(true)}
                >
                  <source src="/media/solem-chroma.mp4" type="video/mp4" />
                </video>

                {!isVideoPlaying && (
                  <div className="absolute inset-0 flex flex-col items-center justify-center bg-black/30 transition-colors hover:bg-black/20">
                    <Button
                      type="button"
                      size="lg"
                      onClick={handlePlayFilm}
                      className="h-11 bg-white px-6 text-black shadow-lg hover:bg-zinc-200"
                    >
                      <Play className="size-4 fill-current" />
                      {t("Play film with sound", "播放影片（有聲）")}
                      <span className="text-xs tabular-nums opacity-65">
                        0:24
                      </span>
                    </Button>
                    {videoError && (
                      <p className="mt-3 rounded-md bg-black/80 px-3 py-1.5 text-xs text-zinc-300">
                        {t("Use the player controls below to start playback.", "請使用下方的播放器控制項開始播放。")}
                      </p>
                    )}
                  </div>
                )}
              </div>
            </div>

            <Separator className="my-20 bg-white/10" />

            <div id="themes" className="scroll-mt-20">
              <div className="flex flex-col justify-between gap-4 sm:flex-row sm:items-end">
                <div className="max-w-2xl">
                  <p className="text-sm font-medium text-zinc-400">
                    {t("14 Living Ambient Themes", "14 種動態光影主題")}
                  </p>
                  <h2 className="mt-2 text-balance text-3xl font-semibold tracking-[-0.03em] text-white sm:text-4xl">
                    {t("Every mood, in motion.", "換一種光影，開始專注。")}
                  </h2>
                  <p className="mt-3 text-base leading-relaxed text-zinc-400">
                    {t("Swipe on the timer to switch themes. Nocturne Grain and Curl Ink are free. Solem Pro unlocks all 14.", "在計時畫面上滑動即可更換主題。「夜曲微粒」與「墨韻流轉」免費；Solem Pro 可使用全部 14 種。")}
                  </p>
                </div>
                <p className="shrink-0 text-sm tabular-nums text-zinc-400">
                  {locale === "en" ? `Showing ${visibleThemes.length} of ${content.featured.length + content.extra.length} themes` : `顯示 ${visibleThemes.length} / ${content.featured.length + content.extra.length} 種主題`}
                </p>
              </div>

              <div className="mt-10 grid grid-cols-2 gap-x-5 gap-y-7 sm:grid-cols-3 lg:grid-cols-4">
                {visibleThemes.map((theme) => (
                  <ThemeTile key={theme.id} theme={theme} locale={locale} />
                ))}
              </div>

              <div className="mt-12 flex justify-center">
                <Button
                  type="button"
                  variant="outline"
                  size="lg"
                  onClick={() => setShowAllThemes((v) => !v)}
                  className="border-zinc-800 bg-zinc-950 text-white hover:bg-zinc-900 hover:text-white"
                >
                  {showAllThemes ? (
                    <>
                      {t("Show fewer themes", "收起部分主題")}
                      <ChevronUp className="size-4" />
                    </>
                  ) : (
                    <>
                      {t("Show all themes", "顯示所有主題")}
                      <ChevronDown className="size-4" />
                    </>
                  )}
                </Button>
              </div>
            </div>
          </div>
        </section>

        <section
          id="achievements"
          className="scroll-mt-14 bg-white py-20 sm:py-28"
        >
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <div className="mx-auto max-w-2xl text-center">
              <p className="text-sm font-medium text-muted-foreground">
                {t("Achievements", "成就")}
              </p>
              <h2 className="mt-2 text-balance text-3xl font-semibold tracking-[-0.03em] text-foreground sm:text-4xl">
                {t("Collect focus badges.", "記錄每一次專注。")}
              </h2>
              <p className="mt-3 text-base leading-relaxed text-muted-foreground">
                {t("Earn your first badge after one session. Keep going to collect badges for hours of focus and daily streaks, then share your favorites.", "完成第一次專注即可獲得徽章。累積專注時數和連續天數，解鎖更多徽章並分享喜歡的成就。")}
              </p>
            </div>

            <div className="mt-10 flex flex-col items-center justify-center gap-10 overflow-hidden rounded-3xl bg-black px-6 py-10 sm:flex-row sm:px-10 md:gap-14">
              <AppScreen
                name="first-session"
                alt={t("The golden badge earned for completing your first focus session", "完成首次專注後取得的金色徽章")}
                className="w-[64%] max-w-[225px] sm:w-[27%]"
              />
              <img
                src="/media/awards-collection.webp"
                width={2160}
                height={1140}
                loading="lazy"
                decoding="async"
                alt={t("The Solem collection of session, focus time, streak, and seasonal badges", "專注次數、時數、連續天數與季節徽章收藏")}
                className="h-auto w-full sm:w-[61%]"
              />
            </div>
          </div>
        </section>

        {/* Native Craft Details — Open pure white grid (zero boxes!) */}
        <section
          id="details"
          className="border-t border-border/80 bg-white py-20 sm:py-28"
        >
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <div className="max-w-2xl">
              <p className="text-sm font-medium text-muted-foreground">
                {t("Details", "更多功能")}
              </p>
              <h2 className="mt-2 text-balance text-3xl font-semibold tracking-[-0.03em] text-foreground sm:text-4xl">
                {t("Native from the first frame.", "為 iPhone 和 iPad 設計。")}
              </h2>
              <p className="mt-3 text-base leading-relaxed text-muted-foreground">
                {t("Open the app and start focusing. Solem runs on iPhone and iPad with no account wall and no cross-app tracking.", "打開 App 就可以開始。支援 iPhone 和 iPad，不必建立帳號，也不進行跨 App 廣告追蹤。")}
              </p>
            </div>

            <div className="mt-14 grid grid-cols-1 gap-x-10 gap-y-12 sm:grid-cols-2 lg:grid-cols-3">
              {DETAILS.map((item, index) => {
                const Icon = item.icon;
                return (
                  <div key={item.title} className="space-y-3">
                    <Icon className="size-5 text-foreground" />
                    <h3 className="text-base font-semibold tracking-tight text-foreground">
                      {t(item.title, content.details[index].title)}
                    </h3>
                    <p className="text-sm leading-relaxed text-muted-foreground">
                      {t(item.body, content.details[index].body)}
                    </p>
                  </div>
                );
              })}
            </div>
          </div>
        </section>

        {/* Pricing — Clean shadcn Tabs + 2 contrast Cards */}
        <section
          id="pricing"
          className="scroll-mt-14 border-t border-border/80 bg-white py-20 sm:py-28"
        >
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <div className="mx-auto max-w-2xl text-center">
              <p className="text-sm font-medium text-muted-foreground">
                {t("Pricing", "方案與價格")}
              </p>
              <h2 className="mt-2 text-balance text-3xl font-semibold tracking-[-0.03em] text-foreground sm:text-4xl">
                {t("Generous free tier. Straightforward Pro.", "免費開始，按需要升級。")}
              </h2>
              <p className="mt-3 text-base leading-relaxed text-muted-foreground">
                {t("Start focusing for free without an account. Upgrade to Solem Pro for all 14 living themes, iOS 26 System Alarm, focus stats, custom tags, Auto-Repeat, iCloud Sync, and Apple Health.", "基本計時與內建聲景免費，不需帳號。Solem Pro 提供全部 14 種主題、iOS 26 或更新版本的系統級鬧鐘提醒、專注統計、自訂標籤、自動循環、iCloud 同步及 Apple 健康。")}
              </p>

              <div className="mt-6 flex justify-center">
                <Tabs
                  value={billing}
                  onValueChange={(value) => setBilling(value as BillingCycle)}
                >
                  <TabsList>
                    <TabsTrigger value="yearly">{t("Yearly", "年繳")}</TabsTrigger>
                    <TabsTrigger value="monthly">{t("Monthly", "月繳")}</TabsTrigger>
                    <TabsTrigger value="lifetime">{t("Lifetime", "終身")}</TabsTrigger>
                  </TabsList>
                </Tabs>
              </div>
            </div>

            <div className="mx-auto mt-10 grid max-w-4xl grid-cols-1 gap-6 md:grid-cols-2">
              {/* Free Plan */}
              <Card className="flex flex-col rounded-2xl shadow-none">
                <CardHeader>
                  <div className="flex items-center justify-between gap-2">
                    <CardTitle className="text-xl">{t("Free", "免費")}</CardTitle>
                    <Badge variant="secondary" className="font-normal">
                      {t("No account", "無需帳號")}
                    </Badge>
                  </div>
                  <CardDescription className="min-h-[40px] leading-relaxed">
                    {t("Everything you need for daily focus, soundscapes, Apple Music, widgets, and achievements.", "日常專注計時、聲景、Apple Music 播放、小工具及成就。")}
                  </CardDescription>
                  <div className="flex items-baseline gap-1.5 pt-4">
                    <span className="text-4xl font-semibold tracking-tight tabular-nums">
                      {t("$0", "免費")}
                    </span>
                    <span className="text-sm text-muted-foreground">
                      {t("forever", "永久")}
                    </span>
                  </div>
                </CardHeader>
                <CardContent className="flex-1">
                  <Separator className="mb-6" />
                  <ul className="space-y-3 text-sm text-muted-foreground">
                    {(locale === "en" ? FREE_PERKS : content.freePerks).map((perk) => (
                      <li key={perk} className="flex items-start gap-2.5">
                        <Check className="mt-0.5 size-4 shrink-0 text-foreground" />
                        <span>{perk}</span>
                      </li>
                    ))}
                  </ul>
                </CardContent>
                <CardFooter>
                  <Button variant="outline" className="w-full" asChild>
                    <a href={APP_STORE_URL}>{t("Download for free", "免費下載")}</a>
                  </Button>
                </CardFooter>
              </Card>

              {/* Pro Plan (Pure Black) */}
              <Card className="dark flex flex-col rounded-2xl border-black bg-black text-white shadow-none">
                <CardHeader>
                  <div className="flex items-center justify-between gap-2">
                    <CardTitle className="text-xl text-white">
                      Solem Pro
                    </CardTitle>
                    <Badge
                      variant="secondary"
                      className="bg-zinc-900 font-normal text-zinc-200"
                    >
                      {plan.badge}
                    </Badge>
                  </div>
                  <CardDescription className="min-h-[40px] leading-relaxed text-zinc-400">
                    {plan.desc}
                  </CardDescription>
                  <div className="flex items-baseline gap-1.5 pt-4">
                    <span className="text-4xl font-semibold tracking-tight tabular-nums text-white">
                      {plan.price}
                    </span>
                    <span className="text-sm text-zinc-400">
                      {plan.cadence}
                    </span>
                  </div>
                </CardHeader>
                <CardContent className="flex-1">
                  <Separator className="mb-6 bg-white/10" />
                  <ul className="space-y-3 text-sm text-zinc-300">
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>{t("Everything in Free", "包含免費方案全部功能")}</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>{t("All 14 living ambient themes", "全部 14 種動態光影主題")}</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>{t("iOS 26 System Alarm (rings through Silent & Focus mode)", "iOS 26+ 系統級鬧鐘提醒（授權啟用後可在靜音與專注模式中響鈴）")}</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>{t("Full focus stats, time by tag, and peak hours", "完整專注統計、標籤分類與高峰時段")}</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>{t("Custom focus tags for any project or routine", "自訂專注標籤")}</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>{t("Auto-Repeat focus and break cycles", "專注與休息自動循環")}</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>{t("Private iCloud Sync and Apple Health Mindful Minutes", "私人 iCloud 同步與 Apple 健康正念分鐘數")}</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>{plan.perk}</span>
                    </li>
                  </ul>
                </CardContent>
                <CardFooter>
                  <Button
                    variant="secondary"
                    className="w-full bg-white text-black hover:bg-zinc-200"
                    asChild
                  >
                    <a href={APP_STORE_URL}>{t("Get Solem on the App Store", "在 App Store 取得 Solem")}</a>
                  </Button>
                </CardFooter>
              </Card>
            </div>

            <p className="mx-auto mt-6 max-w-2xl text-center text-xs leading-relaxed text-muted-foreground">
              {t("Upgrade to Pro in the app. Prices shown are in US dollars and may vary by region.", "在 App 內升級 Pro。此處為美國 App Store 美元參考價格；台灣、香港、澳門等地實際金額以當地 App Store 顯示為準。")}{" "}
              <a className="underline underline-offset-2" href="/support/#billing" hrefLang="en">{t("Billing & trial details", "付款和試用說明（英文）")}</a>
            </p>
          </div>
        </section>

        {/* FAQ — Open shadcn Accordion directly on pure white (no outer wrapper box) */}
        <section
          id="faq"
          className="scroll-mt-14 border-t border-border/80 bg-white py-20 sm:py-28"
        >
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <div className="grid grid-cols-1 gap-10 lg:grid-cols-12">
              <div className="lg:col-span-4 lg:sticky lg:top-24 lg:self-start">
                <p className="text-sm font-medium text-muted-foreground">{t("FAQ", "常見問題")}</p>
                <h2 className="mt-2 text-balance text-3xl font-semibold tracking-[-0.03em] text-foreground">
                  {t("Common questions.", "關於 Solem 的常見問題。")}
                </h2>
                <p className="mt-3 text-sm leading-relaxed text-muted-foreground">
                  {t("Clear answers on alerts, offline soundscapes, privacy, iCloud Drive sync, Apple Health, and Solem Pro.", "了解提醒、離線聲景、隱私權、iCloud Drive 同步、Apple 健康及 Solem Pro。")}
                </p>
                <div className="mt-5">
                  <Button variant="outline" size="sm" asChild>
                    <a href="/support/" hrefLang="en">
                      {t("Visit Support", "支援中心（英文）")}
                      <ArrowUpRight className="size-3.5" />
                    </a>
                  </Button>
                </div>
              </div>

              <div className="lg:col-span-8">
                <Accordion
                  type="single"
                  collapsible
                  defaultValue="q1"
                  className="w-full border-t border-border"
                >
                  {content.faq.map((item) => (
                    <AccordionItem key={item.id} value={item.id}>
                      <AccordionTrigger className="py-5 text-base font-medium hover:no-underline">
                        {item.question}
                      </AccordionTrigger>
                      <AccordionContent className="pb-5 text-sm leading-relaxed text-muted-foreground">
                        {item.answer}
                      </AccordionContent>
                    </AccordionItem>
                  ))}
                </Accordion>
              </div>
            </div>
          </div>
        </section>

        <section className="border-t border-border/80 bg-white py-14 sm:py-16" id="focus-guides">
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <h2 className="text-3xl font-semibold tracking-[-0.03em]">{t("Focus guides", "番茄鐘使用指南")}</h2>
            <div className="mt-6 grid gap-4 sm:grid-cols-3">
              {guidesForLocale(locale).map(guide => <a key={guide.slug} href={guidePath(guide.slug, locale)} className="rounded-xl border border-border p-5 text-sm font-medium hover:bg-secondary"><span className="block">{guide.h1}</span><span className="mt-2 block text-muted-foreground">{guide.description}</span></a>)}
            </div>
          </div>
        </section>

        <section className="bg-white pb-20 sm:pb-28">
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <div className="flex flex-col items-center rounded-3xl bg-[#f5f5f7] px-6 py-16 text-center sm:py-20">
              <img
                src="/media/home-icon.webp"
                width={64}
                height={64}
                alt=""
                className="size-16 rounded-2xl ring-1 ring-black/10"
              />
              <h2 className="mt-5 text-balance text-3xl font-semibold tracking-[-0.03em] sm:text-4xl">
                {t("Start your first session.", "開始第一次專注。")}
              </h2>
              <p className="mt-3 text-muted-foreground">
                {t("Free for iPhone and iPad. No account required.", "iPhone 與 iPad 免費下載，無需建立帳號。")}
              </p>
              <Button size="lg" className="mt-6 rounded-full" asChild>
                <a href={APP_STORE_URL}>
                  {t("Download Solem", "下載 Solem")}
                  <ArrowUpRight />
                </a>
              </Button>
            </div>
          </div>
        </section>
      </main>

      <SiteFooter current="home" locale={locale} />
    </div>
  );
}
