import * as React from "react";
import {
  Accessibility,
  ArrowRight,
  ArrowUpRight,
  Bell,
  Check,
  ChevronDown,
  ChevronUp,
  Cloud,
  Heart,
  Mail,
  Play,
  Repeat,
  Smartphone,
} from "lucide-react";
import { SiteFooter, SiteHeader } from "@/components/site-chrome";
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
    title: "iPhone & iPad native",
    body: "Portrait and landscape layouts built with SwiftUI, Metal, and iOS 26 Liquid Glass controls.",
  },
  {
    icon: Cloud,
    title: "Private iCloud Drive sync",
    body: "Completed focus history, tags, and preferences sync automatically through your own iCloud Drive—free.",
  },
  {
    icon: Heart,
    title: "Apple Health Mindful Minutes",
    body: "Optionally write completed focus time to Apple Health, excluding breaks and pauses. Write-only, never read.",
  },
  {
    icon: Repeat,
    title: "Optional breaks & Auto-repeat",
    body: "Pair countdown sessions with automatic breaks and continuous Auto-repeat cycles without interrupting flow.",
  },
  {
    icon: Accessibility,
    title: "Accessible by design",
    body: "Supports Dynamic Type, VoiceOver, and Reduce Motion across timer controls, stats, and achievements.",
  },
  {
    icon: Bell,
    title: "Respectful alerts & reminders",
    body: "Customizable timer alerts plus an on-device reminder 48 hours before an App Store free trial renews.",
  },
];

const FREE_PERKS = [
  "Countdown (5–180 min) and unlimited ∞ count-up",
  "2 real-time Metal shaders (Simplex Noise & Dusk)",
  "Daily, weekly, monthly, and yearly focus statistics",
  "Work, Study, and Reading tags with weekly comparisons",
  "Home & Lock Screen widgets and Dynamic Island Live Activities",
  "All 13 achievements, private iCloud Drive sync, and Apple Health",
];

function ThemeTile({ theme }: { theme: ThemeItem }) {
  return (
    <div className="group space-y-2.5">
      <div className="aspect-[4/3] overflow-hidden rounded-2xl bg-zinc-900 ring-1 ring-white/10">
        <img
          src={`/media/themes/${theme.id}.webp`}
          width={560}
          height={420}
          loading="lazy"
          decoding="async"
          alt={`${theme.title} real-time Metal shader theme`}
          className="size-full object-cover transition-transform duration-300 group-hover:scale-[1.03]"
        />
      </div>
      <div className="flex items-center justify-between gap-2 px-0.5">
        <span className="truncate text-sm font-medium text-zinc-100">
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
        {/* Hero — Pure white, open stage (no box around phones) */}
        <section className="mx-auto max-w-6xl px-4 pt-16 pb-12 sm:px-6 sm:pt-24 sm:pb-16 lg:px-8">
          <div className="mx-auto max-w-3xl text-center">
            <h1 className="text-balance text-4xl font-semibold tracking-[-0.035em] text-foreground sm:text-5xl lg:text-[64px] lg:leading-[1.05]">
              Make time for focus.
            </h1>
            <p className="mx-auto mt-5 max-w-2xl text-pretty text-base leading-relaxed text-muted-foreground sm:text-lg">
              A calm, native focus timer shaped by light, Liquid Glass, and 14
              curated Metal themes. Built-in piano &amp; nature soundscapes,
              Apple Music, Live Activities, iCloud sync, and Apple Health.
            </p>
            <div className="mt-8 flex flex-wrap items-center justify-center gap-3">
              <Button size="lg" asChild>
                <a href="#film">
                  <Play className="size-4 fill-current" />
                  Watch film
                  <span className="text-xs tabular-nums opacity-70">0:24</span>
                </a>
              </Button>
              <Button variant="outline" size="lg" asChild>
                <a href="#themes">
                  Explore 14 themes
                  <ArrowRight className="size-4" />
                </a>
              </Button>
            </div>
          </div>

          {/* Real 3-iPhone Product Showcase directly on pure white */}
          <div className="mx-auto mt-14 flex max-w-4xl items-end justify-center gap-6 overflow-hidden pt-4 lg:gap-10">
            <figure className="hidden w-[225px] shrink-0 translate-y-6 md:block lg:w-[255px]">
              <img
                src="/media/screen-running.webp"
                width={720}
                height={1350}
                alt="Solem active countdown session rendered with a live Metal shader"
                className="h-auto w-full drop-shadow-[0_24px_36px_rgba(0,0,0,0.12)]"
              />
            </figure>
            <figure className="z-10 w-[250px] shrink-0 sm:w-[280px] lg:w-[305px]">
              <img
                src="/media/screen-idle.webp"
                width={720}
                height={1350}
                alt="Solem idle focus timer ready to start a 25-minute session"
                className="h-auto w-full drop-shadow-[0_28px_44px_rgba(0,0,0,0.16)]"
              />
            </figure>
            <figure className="hidden w-[225px] shrink-0 translate-y-6 md:block lg:w-[255px]">
              <img
                src="/media/screen-achievements.webp"
                width={720}
                height={1350}
                alt="Solem Achievements screen with sculpted milestone medals"
                className="h-auto w-full drop-shadow-[0_24px_36px_rgba(0,0,0,0.12)]"
              />
            </figure>
          </div>
        </section>

        {/* Bento Features — Borderless Mobbin/Oku surfaces (zero box-in-box) */}
        <section id="features" className="bg-white py-20 sm:py-28">
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <div className="max-w-2xl">
              <p className="text-sm font-medium text-muted-foreground">
                Features
              </p>
              <h2 className="mt-2 text-balance text-3xl font-semibold tracking-[-0.03em] text-foreground sm:text-4xl">
                Everything a session asks for. Nothing it doesn’t.
              </h2>
              <p className="mt-3 text-base leading-relaxed text-muted-foreground">
                Designed around quiet legibility and native iOS ergonomics—from
                the tactile duration ruler to Dynamic Island and weekly stats.
              </p>
            </div>

            <div className="mt-12 grid grid-cols-1 gap-6 lg:grid-cols-12">
              {/* Tile 1: Duration Ruler + Infinity (single borderless #f5f5f7 surface) */}
              <div className="flex flex-col overflow-hidden rounded-3xl bg-[#f5f5f7] px-7 pt-8 pb-0 sm:px-9 sm:pt-10 lg:col-span-7">
                <div className="max-w-md">
                  <h3 className="text-2xl font-semibold tracking-[-0.02em] text-foreground">
                    Set your own pace
                  </h3>
                  <p className="mt-2 text-sm leading-relaxed text-muted-foreground">
                    Dial any duration from 5 to 180 minutes on a tactile ruler,
                    or switch to unlimited ∞ count-up for open-ended flow.
                    Optional breaks are included free; unlock Auto-repeat with Solem Pro.
                  </p>
                </div>
                <div className="mt-auto flex flex-col items-center gap-6 pt-8">
                  <img
                    src="/media/pill-infinity.webp"
                    width={460}
                    height={176}
                    loading="lazy"
                    decoding="async"
                    alt="Unlimited open-ended focus pill control"
                    className="h-auto w-40 rounded-full shadow-sm sm:w-44"
                  />
                  <img
                    src="/media/screen-ruler.webp"
                    width={720}
                    height={1350}
                    loading="lazy"
                    decoding="async"
                    alt="Solem tactile duration ruler on iPhone"
                    className="h-auto w-52 drop-shadow-[0_20px_32px_rgba(0,0,0,0.12)] sm:w-56"
                  />
                </div>
              </div>

              {/* Tile 2: Live Activities (single pure black surface, no nested inner boxes) */}
              <div className="dark flex flex-col overflow-hidden rounded-3xl bg-black px-7 py-8 text-white sm:px-9 sm:py-10 lg:col-span-5">
                <div>
                  <h3 className="text-2xl font-semibold tracking-[-0.02em] text-white">
                    Your timer, at a glance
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

              {/* Tile 3: Focus Stats (single borderless #f5f5f7 surface — no nested border boxes) */}
              <div className="flex flex-col overflow-hidden rounded-3xl bg-[#f5f5f7] px-7 py-8 sm:px-9 sm:py-10 lg:col-span-5">
                <div>
                  <h3 className="text-2xl font-semibold tracking-[-0.02em] text-foreground">
                    See your focus add up
                  </h3>
                  <p className="mt-2 text-sm leading-relaxed text-muted-foreground">
                    Daily, weekly, monthly, and yearly charts with Work, Study,
                    and Reading tags plus weekly comparisons. Pro unlocks custom
                    tags and peak focus hours.
                  </p>
                </div>
                <div className="mt-auto pt-8">
                  <img
                    src="/media/stats-week.webp"
                    width={886}
                    height={850}
                    loading="lazy"
                    decoding="async"
                    alt="Solem weekly focus statistics breakdown"
                    className="h-auto w-full rounded-2xl shadow-[0_8px_24px_rgba(0,0,0,0.06)]"
                  />
                </div>
              </div>

              {/* Tile 4: Share + Sculpted Medals (single borderless #f5f5f7 surface) */}
              <div className="flex flex-col overflow-hidden rounded-3xl bg-[#f5f5f7] px-7 pt-8 pb-0 sm:px-9 sm:pt-10 lg:col-span-7">
                <div className="max-w-md">
                  <h3 className="text-2xl font-semibold tracking-[-0.02em] text-foreground">
                    Share your wins in full color
                  </h3>
                  <p className="mt-2 text-sm leading-relaxed text-muted-foreground">
                    Create focus cards rendered directly on your device using
                    your active shader theme, and collect sculpted medals as
                    your habit compounds.
                  </p>
                </div>
                <div className="mt-auto flex items-end justify-center gap-4 pt-8 sm:gap-8">
                  <div className="mb-10 hidden flex-col gap-5 sm:flex">
                    <img
                      src="/media/awards/sessions-10.webp"
                      width={160}
                      height={160}
                      loading="lazy"
                      decoding="async"
                      alt="10 sessions medal"
                      className="size-20 object-contain drop-shadow-md"
                    />
                    <img
                      src="/media/awards/streak-7.webp"
                      width={160}
                      height={160}
                      loading="lazy"
                      decoding="async"
                      alt="7-day streak medal"
                      className="size-20 object-contain drop-shadow-md"
                    />
                  </div>
                  <img
                    src="/media/screen-share.webp"
                    width={720}
                    height={1350}
                    loading="lazy"
                    decoding="async"
                    alt="Solem shareable focus summary card on iPhone"
                    className="h-auto w-48 drop-shadow-[0_20px_32px_rgba(0,0,0,0.14)] sm:w-52"
                  />
                  <div className="mb-10 hidden flex-col gap-5 sm:flex">
                    <img
                      src="/media/awards/sessions-100.webp"
                      width={160}
                      height={160}
                      loading="lazy"
                      decoding="async"
                      alt="100 sessions medal"
                      className="size-20 object-contain drop-shadow-md"
                    />
                    <img
                      src="/media/awards/hours-25.webp"
                      width={160}
                      height={160}
                      loading="lazy"
                      decoding="async"
                      alt="25 hours of focus medal"
                      className="size-20 object-contain drop-shadow-md"
                    />
                  </div>
                </div>
              </div>
            </div>
          </div>
        </section>

        {/* Pure-Black Film + 32 Real Metal Shaders Band */}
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
                  Every theme in Solem is a live GPU shader written in Metal—not
                  a looped video—so motion stays fluid and crisp at 60 fps.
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

            {/* 32 Real Metal Shaders Gallery */}
            <div id="themes" className="scroll-mt-20">
              <div className="flex flex-col justify-between gap-4 sm:flex-row sm:items-end">
                <div className="max-w-2xl">
                  <p className="text-sm font-medium text-zinc-400">
                    14 Curated Themes
                  </p>
                  <h2 className="mt-2 text-balance text-3xl font-semibold tracking-[-0.03em] text-white sm:text-4xl">
                    Every mood, rendered live.
                  </h2>
                  <p className="mt-3 text-base leading-relaxed text-zinc-400">
                    Each theme is rendered live on-device with Metal. Nocturne
                    Grain and Curl Ink are free forever; unlock all 14 with
                    Solem Pro.
                  </p>
                </div>
                <p className="shrink-0 text-sm tabular-nums text-zinc-400">
                  {showAllThemes ? "Showing all themes" : "Showing 12 previews"}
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

        {/* Achievements Showcase — Single unified visual */}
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
                Earn sculpted glass blooms, brushed metal hour plaques, streak
                hexagons, and seasonal editions as your focus habit builds—all
                free and inspectable in 3D.
              </p>
            </div>

            <div className="mt-12 overflow-hidden rounded-3xl bg-[#f5f5f7] px-4 py-8 sm:px-10 sm:py-12">
              <img
                src="/media/awards-collection.webp"
                width={2160}
                height={1140}
                loading="lazy"
                decoding="async"
                alt="Solem focus badges collection featuring four sculpted glass session blooms, four brushed metal focus hour plaques, four metallic streak hexagons, and the limited-edition Christmas 2026 shield"
                className="mx-auto h-auto w-full max-w-5xl"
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
                Native Craft
              </p>
              <h2 className="mt-2 text-balance text-3xl font-semibold tracking-[-0.03em] text-foreground sm:text-4xl">
                Native from the first frame.
              </h2>
              <p className="mt-3 text-base leading-relaxed text-muted-foreground">
                No accounts, no cross-app tracking, and no web views—just
                thoughtful iOS and iPadOS craftsmanship.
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
                when you want all 14 curated themes, custom tags, and peak focus
                hours.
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
                    Everything you need for daily focus, sync, widgets, and
                    achievements.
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
                    <a href="#film">Preview Solem</a>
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
                      <span>Everything in Free, always on your device</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>All 14 real-time Metal themes</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>Auto-repeat focus and break cycles</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>Custom focus tags for any project or routine</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>Peak focus hours in weekly statistics</span>
                    </li>
                    <li className="flex items-start gap-2.5">
                      <Check className="mt-0.5 size-4 shrink-0 text-white" />
                      <span>Share focus cards styled in any Pro shader</span>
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
                    <a href="/support/#billing">Billing &amp; trial details</a>
                  </Button>
                </CardFooter>
              </Card>
            </div>

            <p className="mx-auto mt-6 max-w-2xl text-center text-xs leading-relaxed text-muted-foreground">
              Purchases are billed through the App Store. Your tags and focus
              history remain safely on your device and in iCloud Drive even if
              Solem Pro expires.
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
                  Clear answers on privacy, iCloud Drive sync, Apple Health, and
                  Solem Pro.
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

        {/* Closing CTA — Open borderless surface */}
        <section className="bg-white pb-20 sm:pb-28">
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <div className="flex flex-col items-center rounded-3xl bg-[#f5f5f7] px-6 py-16 text-center sm:px-12 sm:py-20">
              <img
                src="/media/home-icon.webp"
                width={48}
                height={48}
                alt=""
                className="size-12 rounded-xl ring-1 ring-black/10"
              />
              <h2 className="mt-5 text-balance text-3xl font-semibold tracking-[-0.03em] text-foreground sm:text-4xl">
                Quiet software for deep work.
              </h2>
              <p className="mt-3 max-w-xl text-sm leading-relaxed text-muted-foreground sm:text-base">
                Solem is in development for iPhone and iPad. Watch the Chroma
                film or email Aspectly Labs with feedback and questions.
              </p>
              <div className="mt-8 flex flex-wrap items-center justify-center gap-3">
                <Button size="lg" asChild>
                  <a href="#film">
                    <Play className="size-4 fill-current" />
                    Watch film
                  </a>
                </Button>
                <Button
                  variant="outline"
                  size="lg"
                  className="bg-white"
                  asChild
                >
                  <a href="mailto:support@getsolem.com">
                    <Mail className="size-4" />
                    support@getsolem.com
                  </a>
                </Button>
              </div>
            </div>
          </div>
        </section>
      </main>

      <SiteFooter current="home" />
    </div>
  );
}
