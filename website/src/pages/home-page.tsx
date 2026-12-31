import * as React from "react";
import { GUIDES, guidePath } from "@/data/guides";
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
  EXTRA_THEMES,
  FAQ_ITEMS,
  FEATURED_THEMES,
  PRO_PLANS,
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

function ThemeTile({ theme }: { theme: ThemeItem }) {
  return (
    <div className="group space-y-2.5">
      <div className="aspect-[4/3] overflow-hidden rounded-2xl bg-zinc-900 ring-1 ring-white/10">
        <img
          src={`/media/themes/${theme.id}.webp`}
          width={560}
          height={747}
          loading="lazy"
          decoding="async"
          alt={`${theme.title} living ambient theme`}
          className="size-full object-cover transition-transform duration-300 group-hover:scale-[1.03]"
        />
      </div>
      <div className="flex items-center justify-between gap-2 px-0.5">
        <span className="min-w-0 text-sm font-medium wrap-anywhere text-zinc-100">
          {theme.title}
        </span>
        {theme.tier === "Free" ? (
          <Badge className="bg-white px-2 py-0 text-[11px] font-medium text-black hover:bg-white">
            Free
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

export function HomePage() {
  const [showAllThemes, setShowAllThemes] = React.useState(false);
  const [billing, setBilling] = React.useState<BillingCycle>("yearly");
  const [isVideoPlaying, setIsVideoPlaying] = React.useState(false);
  const [videoError, setVideoError] = React.useState(false);
  const videoRef = React.useRef<HTMLVideoElement | null>(null);

  const visibleThemes = showAllThemes
    ? [...FEATURED_THEMES, ...EXTRA_THEMES]
    : FEATURED_THEMES;

  const plan = PRO_PLANS[billing];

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
      <SiteHeader current="home" />

      <main id="main" tabIndex={-1}>
        <section className="mx-auto max-w-6xl px-5 pt-12 pb-10 text-center sm:pt-14 lg:px-8">
          <h1 className="text-balance text-[clamp(1.75rem,9vw,4.25rem)] leading-[1.05] font-semibold tracking-[-0.055em]">
            Make time for focus.
          </h1>
          <p className="mx-auto mt-4 max-w-xl text-base leading-relaxed text-balance text-muted-foreground sm:text-lg">
            A quiet Pomodoro and focus timer for iPhone and iPad. Living ambient
            themes, 15 offline soundscapes, and Apple Music, with no account
            required.
          </p>
          <div className="mt-6 flex flex-wrap items-center justify-center gap-x-6 gap-y-4">
            <a href={APP_STORE_URL} className="rounded-lg focus-visible:outline-2 focus-visible:outline-offset-4">
              <img
                src="/media/download-on-the-app-store.svg"
                width={144}
                height={48}
                alt="Download on the App Store"
                className="h-12 w-auto"
              />
            </a>
            <a href="#film" className="inline-flex min-h-11 items-center gap-2 text-sm font-medium hover:underline">
              <Play className="size-4 fill-current" />
              Watch film
              <span className="hidden text-xs text-muted-foreground tabular-nums min-[350px]:inline">0:24</span>
            </a>
          </div>

          <div className="mx-auto mt-11 flex max-w-[790px] items-center justify-center gap-[5%]">
            <AppScreen
              name="solar-horizon"
              alt="45-minute timer with the Solar Horizon theme"
              className="hidden w-[28%] sm:block"
            />
            <AppScreen
              name="amber-sun"
              alt="Solem set to 25 minutes with the Amber Sun theme"
              className="w-[min(70%,244px)] sm:w-[33%]"
              eager
            />
            <AppScreen
              name="dusk"
              alt="Open-ended timer with the Dusk theme"
              className="hidden w-[28%] sm:block"
            />
          </div>
        </section>

        <section id="features" className="scroll-mt-14 bg-white py-16 sm:py-24">
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <h2 className="text-balance text-3xl font-semibold tracking-[-0.03em] sm:text-4xl">
              A closer look at Solem.
            </h2>
            <div className="mt-9 grid grid-cols-1 gap-6 lg:grid-cols-12">
              <div className="flex flex-col overflow-hidden rounded-3xl bg-[#f5f5f7] p-7 sm:p-9 lg:col-span-7">
                <h3 className="text-2xl font-semibold tracking-[-0.02em]">
                  Set a time limit. Or don’t.
                </h3>
                <p className="mt-2 max-w-md text-sm leading-relaxed text-muted-foreground">
                  Slide the ruler to choose 5 to 180 minutes. For an open-ended
                  session, slide to ∞ and stop when you’re done.
                </p>
                <div className="my-auto flex items-center justify-center gap-[8%] pt-9">
                  <AppScreen name="duration" alt="Solem’s duration ruler set to 25 minutes" className="w-[44%] max-w-[190px]" />
                  <AppScreen name="unlimited" alt="Open-ended timer with the Aurora Silk theme" className="w-[44%] max-w-[190px]" />
                </div>
              </div>

              <div className="dark flex flex-col overflow-hidden rounded-3xl bg-black px-7 py-8 text-white sm:px-9 sm:py-10 lg:col-span-5">
                <div>
                  <h3 className="text-2xl font-semibold tracking-[-0.02em] text-white">
                    Your timer at a glance.
                  </h3>
                  <p className="mt-2 text-sm leading-relaxed text-zinc-400">
                    Live Activities carry your countdown to the Lock Screen and
                    Dynamic Island, paired with Home Screen and Lock Screen
                    widgets.
                  </p>
                </div>
                <div className="mt-auto flex flex-col justify-center gap-6 pt-10">
                  <div className="space-y-2.5">
                    <p className="text-xs font-medium text-zinc-500">
                      Dynamic Island
                    </p>
                    <img
                      src="/media/live-island.webp"
                      width={960}
                      height={288}
                      loading="lazy"
                      decoding="async"
                      alt="Solem Live Activity in Dynamic Island"
                      className="h-auto w-full rounded-2xl"
                    />
                  </div>
                  <div className="space-y-2.5">
                    <p className="text-xs font-medium text-zinc-500">
                      Lock Screen
                    </p>
                    <img
                      src="/media/live-lock.webp"
                      width={960}
                      height={293}
                      loading="lazy"
                      decoding="async"
                      alt="Solem Live Activity on iOS Lock Screen"
                      className="h-auto w-full rounded-2xl"
                    />
                  </div>
                </div>
              </div>

              <div className="flex flex-col overflow-hidden rounded-3xl bg-[#f5f5f7] p-7 sm:p-9 lg:col-span-5">
                <h3 className="text-2xl font-semibold tracking-[-0.02em]">
                  See where your time goes.
                </h3>
                <p className="mt-2 text-sm leading-relaxed text-muted-foreground">
                  Compare weeks, see time by tag, and find your most focused
                  hours with Solem Pro.
                </p>
                <AppScreen
                  name="weekly-stats"
                  alt="Solem Pro weekly chart with sample time split between Work, Study, and Reading"
                  className="mx-auto mt-9 w-[68%] max-w-[218px]"
                />
              </div>

              <div className="flex flex-col overflow-hidden rounded-3xl bg-[#eef3ef] p-7 sm:p-9 lg:col-span-7">
                <h3 className="text-2xl font-semibold tracking-[-0.02em]">
                  Piano, rain, or your playlist.
                </h3>
                <p className="mt-2 max-w-md text-sm leading-relaxed text-muted-foreground">
                  Choose from 15 built-in soundscapes or play a playlist
                  from your Apple Music library.
                </p>
                <div className="my-auto flex items-center justify-center gap-[8%] pt-9">
                  <AppScreen name="classical" alt="Classical soundscapes with Clair de Lune selected" className="w-[44%] max-w-[210px]" />
                  <AppScreen name="nature" alt="Nature soundscapes including light rain, ocean waves, and forest wind" className="w-[44%] max-w-[210px]" />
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
                  Watch light move in real time.
                </h2>
                <p className="mt-3 text-base leading-relaxed text-zinc-400">
                  See how light, color, and texture shift as the timer runs.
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
                      Play film with sound
                      <span className="text-xs tabular-nums opacity-65">
                        0:24
                      </span>
                    </Button>
                    {videoError && (
                      <p className="mt-3 rounded-md bg-black/80 px-3 py-1.5 text-xs text-zinc-300">
                        Use the player controls below to start playback.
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
                    14 Living Ambient Themes
                  </p>
                  <h2 className="mt-2 text-balance text-3xl font-semibold tracking-[-0.03em] text-white sm:text-4xl">
                    Every mood, in motion.
                  </h2>
                  <p className="mt-3 text-base leading-relaxed text-zinc-400">
                    Swipe on the timer to switch themes. Nocturne Grain and Curl
                    Ink are free. Solem Pro unlocks all 14.
                  </p>
                </div>
                <p className="shrink-0 text-sm tabular-nums text-zinc-400">
                  Showing {visibleThemes.length} of {FEATURED_THEMES.length + EXTRA_THEMES.length} themes
                </p>
              </div>

              <div className="mt-10 grid grid-cols-2 gap-x-5 gap-y-7 sm:grid-cols-3 lg:grid-cols-4">
                {visibleThemes.map((theme) => (
                  <ThemeTile key={theme.id} theme={theme} />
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
                      Show fewer themes
                      <ChevronUp className="size-4" />
                    </>
                  ) : (
                    <>
                      Show all themes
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
                Achievements
              </p>
              <h2 className="mt-2 text-balance text-3xl font-semibold tracking-[-0.03em] text-foreground sm:text-4xl">
                Collect focus badges.
              </h2>
              <p className="mt-3 text-base leading-relaxed text-muted-foreground">
                Earn your first badge after one session. Keep going to collect
                badges for hours of focus and daily streaks, then share your favorites.
              </p>
            </div>

            <div className="mt-10 flex flex-col items-center justify-center gap-10 overflow-hidden rounded-3xl bg-black px-6 py-10 sm:flex-row sm:px-10 md:gap-14">
              <AppScreen
                name="first-session"
                alt="The golden badge earned for completing your first focus session"
                className="w-[64%] max-w-[225px] sm:w-[27%]"
              />
              <img
                src="/media/awards-collection.webp"
                width={2160}
                height={1140}
                loading="lazy"
                decoding="async"
                alt="The Solem collection of session, focus time, streak, and seasonal badges"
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
                Details
              </p>
              <h2 className="mt-2 text-balance text-3xl font-semibold tracking-[-0.03em] text-foreground sm:text-4xl">
                Native from the first frame.
              </h2>
              <p className="mt-3 text-base leading-relaxed text-muted-foreground">
                Open the app and start focusing. Solem runs on iPhone and iPad
                with no account wall and no cross-app tracking.
              </p>
            </div>

            <div className="mt-14 grid grid-cols-1 gap-x-10 gap-y-12 sm:grid-cols-2 lg:grid-cols-3">
              {DETAILS.map((item) => {
                const Icon = item.icon;
                return (
                  <div key={item.title} className="space-y-3">
                    <Icon className="size-5 text-foreground" />
                    <h3 className="text-base font-semibold tracking-tight text-foreground">
                      {item.title}
                    </h3>
                    <p className="text-sm leading-relaxed text-muted-foreground">
                      {item.body}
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
                Pricing
              </p>
              <h2 className="mt-2 text-balance text-3xl font-semibold tracking-[-0.03em] text-foreground sm:text-4xl">
                Generous free tier. Straightforward Pro.
              </h2>
              <p className="mt-3 text-base leading-relaxed text-muted-foreground">
                Start focusing for free without an account. Upgrade to Solem Pro
                for all 14 living themes, iOS 26 System Alarm, focus stats,
                custom tags, Auto-Repeat, iCloud Sync, and Apple Health.
              </p>

              <div className="mt-6 flex justify-center">
                <Tabs
                  value={billing}
                  onValueChange={(value) => setBilling(value as BillingCycle)}
                >
                  <TabsList>
                    <TabsTrigger value="yearly">Yearly</TabsTrigger>
                    <TabsTrigger value="monthly">Monthly</TabsTrigger>
                    <TabsTrigger value="lifetime">Lifetime</TabsTrigger>
                  </TabsList>
                </Tabs>
              </div>
            </div>

            <div className="mx-auto mt-10 grid max-w-4xl grid-cols-1 gap-6 md:grid-cols-2">
              {/* Free Plan */}
              <Card className="flex flex-col rounded-2xl shadow-none">
                <CardHeader>
                  <div className="flex items-center justify-between gap-2">
                    <CardTitle className="text-xl">Free</CardTitle>
                    <Badge variant="secondary" className="font-normal">
                      No account
                    </Badge>
                  </div>
                  <CardDescription className="min-h-[40px] leading-relaxed">
                    Everything you need for daily focus, soundscapes, Apple
                    Music, widgets, and achievements.
                  </CardDescription>
                  <div className="flex items-baseline gap-1.5 pt-4">
                    <span className="text-4xl font-semibold tracking-tight tabular-nums">
                      $0
                    </span>
                    <span className="text-sm text-muted-foreground">
                      forever
                    </span>
                  </div>
                </CardHeader>
                <CardContent className="flex-1">
                  <Separator className="mb-6" />
                  <ul className="space-y-3 text-sm text-muted-foreground">
                    {FREE_PERKS.map((perk) => (
                      <li key={perk} className="flex items-start gap-2.5">
                        <Check className="mt-0.5 size-4 shrink-0 text-foreground" />
                        <span>{perk}</span>
                      </li>
                    ))}
                  </ul>
                </CardContent>
                <CardFooter>
                  <Button variant="outline" className="w-full" asChild>
                    <a href={APP_STORE_URL}>Download for free</a>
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
                      <span>Everything in Free</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>All 14 living ambient themes</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>iOS 26 System Alarm (rings through Silent &amp; Focus mode)</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>Full focus stats, time by tag, and peak hours</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>Custom focus tags for any project or routine</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>Auto-Repeat focus and break cycles</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>Private iCloud Sync and Apple Health Mindful Minutes</span>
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
                    <a href={APP_STORE_URL}>Get Solem on the App Store</a>
                  </Button>
                </CardFooter>
              </Card>
            </div>

            <p className="mx-auto mt-6 max-w-2xl text-center text-xs leading-relaxed text-muted-foreground">
              Upgrade to Pro in the app. Prices shown are in US dollars and may vary by region.{" "}
              <a className="underline underline-offset-2" href="/support/#billing">Billing &amp; trial details</a>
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
                <p className="text-sm font-medium text-muted-foreground">FAQ</p>
                <h2 className="mt-2 text-balance text-3xl font-semibold tracking-[-0.03em] text-foreground">
                  Common questions.
                </h2>
                <p className="mt-3 text-sm leading-relaxed text-muted-foreground">
                  Clear answers on alerts, offline soundscapes, privacy, iCloud
                  Drive sync, Apple Health, and Solem Pro.
                </p>
                <div className="mt-5">
                  <Button variant="outline" size="sm" asChild>
                    <a href="/support/">
                      Visit Support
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
                  {FAQ_ITEMS.map((item) => (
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
            <h2 className="text-3xl font-semibold tracking-[-0.03em]">Focus guides</h2>
            <div className="mt-6 grid gap-4 sm:grid-cols-3">
              {GUIDES.map(guide => <a key={guide.slug} href={guidePath(guide.slug)} className="rounded-xl border border-border p-5 text-sm font-medium hover:bg-secondary"><span className="block">{guide.h1}</span><span className="mt-2 block text-muted-foreground">{guide.description}</span></a>)}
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
                Start your first session.
              </h2>
              <p className="mt-3 text-muted-foreground">
                Free for iPhone and iPad. No account required.
              </p>
              <Button size="lg" className="mt-6 rounded-full" asChild>
                <a href={APP_STORE_URL}>
                  Download Solem
                  <ArrowUpRight />
                </a>
              </Button>
            </div>
          </div>
        </section>
      </main>

      <SiteFooter current="home" />
    </div>
  );
}
