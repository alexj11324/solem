import { Mail } from "lucide-react";
import { SiteFooter, SiteHeader } from "@/components/site-chrome";
import { Button } from "@/components/ui/button";
import { Separator } from "@/components/ui/separator";

const TOC = [
  { href: "#contact", label: "Contact Solem" },
  { href: "#timer-notifications", label: "Timer and notifications" },
  { href: "#billing", label: "Solem Pro and billing" },
  { href: "#credits", label: "Audio credits" },
];

export function SupportPage() {
  return (
    <div className="min-h-screen bg-white text-foreground">
      <SiteHeader current="support" />

      <main id="main" tabIndex={-1}>
        <section className="border-b border-border/80 bg-white py-14 sm:py-16">
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <p className="text-sm font-medium text-muted-foreground">
              Help Center · Support
            </p>
            <h1 className="mt-3 text-3xl font-semibold tracking-[-0.03em] text-foreground sm:text-4xl">
              Solem Support
            </h1>
            <p className="mt-3 max-w-2xl text-base leading-relaxed text-muted-foreground">
              Get help with your focus timer, notifications, widgets, or Solem
              Pro.
            </p>
          </div>
        </section>

        <div className="mx-auto max-w-6xl px-4 py-12 sm:px-6 lg:px-8 lg:py-16">
          <div className="grid grid-cols-1 gap-12 lg:grid-cols-12">
            <aside
              className="space-y-8 lg:col-span-4 lg:sticky lg:top-24 lg:self-start"
              aria-label="Support topics"
            >
              <div>
                <p className="text-xs font-semibold text-foreground">Topics</p>
                <nav
                  className="mt-3 flex flex-col gap-1"
                  aria-label="Support sections"
                >
                  {TOC.map((item) => (
                    <a
                      key={item.href}
                      href={item.href}
                      className="rounded-md py-1.5 text-sm text-muted-foreground transition-colors hover:text-foreground"
                    >
                      {item.label}
                    </a>
                  ))}
                </nav>
              </div>

              <div className="rounded-2xl bg-[#f5f5f7] p-6">
                <h2 className="text-sm font-semibold text-foreground">
                  Email Aspectly Labs
                </h2>
                <p className="mt-1.5 text-sm leading-relaxed text-muted-foreground">
                  Include your device model, iOS or iPadOS version, and Solem
                  version if reporting an issue.
                </p>
                <div className="mt-4">
                  <Button
                    variant="outline"
                    size="sm"
                    className="w-full justify-start bg-white"
                    asChild
                  >
                    <a href="mailto:support@getsolem.com">
                      <Mail className="size-3.5" />
                      support@getsolem.com
                    </a>
                  </Button>
                </div>
              </div>
            </aside>

            <div className="space-y-10 lg:col-span-8">
              <section
                id="contact"
                aria-labelledby="contact-title"
                className="scroll-mt-24 rounded-2xl bg-[#f5f5f7] p-7 sm:p-8"
              >
                <h2
                  id="contact-title"
                  className="text-xl font-semibold tracking-tight text-foreground"
                >
                  Contact Solem
                </h2>
                <p className="mt-3 text-sm leading-7 text-muted-foreground">
                  Solem is made by Aspectly Labs. Email us for help or to share
                  feedback. For an app issue, describe what happened and include
                  your device model, iOS or iPadOS version, and Solem version if
                  available.
                </p>
                <div className="mt-5">
                  <Button asChild>
                    <a href="mailto:support@getsolem.com">
                      <Mail className="size-4" />
                      support@getsolem.com
                    </a>
                  </Button>
                </div>
              </section>

              <section
                id="timer-notifications"
                className="scroll-mt-24 space-y-6"
              >
                <h2 className="text-xl font-semibold tracking-tight text-foreground">
                  Timer and notifications
                </h2>
                <div className="space-y-6 text-sm leading-7 text-muted-foreground">
                  <div className="space-y-1.5">
                    <h3 className="text-base font-medium text-foreground">
                      How do I start a session?
                    </h3>
                    <p>
                      Tap the timer to choose a duration, then tap Play. Choose{" "}
                      <strong className="font-medium text-foreground">∞</strong>{" "}
                      for an open-ended focus session.
                    </p>
                  </div>

                  <div className="space-y-1.5">
                    <h3 className="text-base font-medium text-foreground">
                      Why didn’t I get a timer alert?
                    </h3>
                    <p>
                      On your device, open{" "}
                      <strong className="font-medium text-foreground">
                        Settings → Notifications → Solem
                      </strong>{" "}
                      and check that{" "}
                      <strong className="font-medium text-foreground">
                        Allow Notifications
                      </strong>{" "}
                      is on. A Focus mode can also silence alerts. For the timer
                      sound while using Solem, check{" "}
                      <strong className="font-medium text-foreground">
                        Sound &amp; Haptics
                      </strong>{" "}
                      in the app’s Settings.
                    </p>
                  </div>

                  <div className="space-y-1.5">
                    <h3 className="text-base font-medium text-foreground">
                      How do I add the widget?
                    </h3>
                    <p>
                      Open Solem once, then look for{" "}
                      <strong className="font-medium text-foreground">
                        Solem Timer
                      </strong>{" "}
                      in the widget gallery. You can add it to the Home Screen
                      or Lock Screen.
                    </p>
                  </div>
                </div>
              </section>

              <Separator />

              <section id="billing" className="scroll-mt-24 space-y-6">
                <h2 className="text-xl font-semibold tracking-tight text-foreground">
                  Solem Pro and billing
                </h2>
                <div className="space-y-6 text-sm leading-7 text-muted-foreground">
                  <div className="space-y-2">
                    <h3 className="text-base font-medium text-foreground">
                      How do I get a free trial reminder?
                    </h3>
                    <p>
                      Once your free trial starts, Solem uses the trial end date
                      from the App Store to schedule a notification on your
                      device 48 hours before your trial ends. Allow
                      notifications when iOS asks. If you previously declined,
                      open{" "}
                      <strong className="font-medium text-foreground">
                        Settings → Notifications → Solem
                      </strong>{" "}
                      on your device and turn on{" "}
                      <strong className="font-medium text-foreground">
                        Allow Notifications
                      </strong>
                      , then reopen Solem. Reminders are available while more
                      than two days remain and your subscription is set to
                      renew.
                    </p>
                    <p>
                      If you change or cancel your subscription outside Solem,
                      reopen the app to refresh the reminder. A Focus mode or
                      notification summary can delay alerts. Turning off
                      notifications does not cancel your subscription.
                    </p>
                  </div>

                  <div className="space-y-1.5">
                    <h3 className="text-base font-medium text-foreground">
                      How do I restore a purchase?
                    </h3>
                    <p>
                      Use the Apple Account you originally purchased with. In
                      Solem, go to{" "}
                      <strong className="font-medium text-foreground">
                        Settings → Solem Pro
                      </strong>
                      , then tap{" "}
                      <strong className="font-medium text-foreground">
                        Restore
                      </strong>
                      .
                    </p>
                  </div>

                  <div className="space-y-1.5">
                    <h3 className="text-base font-medium text-foreground">
                      How do I manage or cancel my subscription?
                    </h3>
                    <p>
                      On your iPhone or iPad, go to{" "}
                      <strong className="font-medium text-foreground">
                        Settings → your name → Subscriptions
                      </strong>{" "}
                      and select Solem. See{" "}
                      <a
                        href="https://support.apple.com/118428"
                        className="font-medium text-foreground underline underline-offset-4 hover:text-foreground/80"
                      >
                        Apple’s subscription cancellation instructions
                      </a>{" "}
                      for help.
                    </p>
                  </div>

                  <div className="space-y-1.5">
                    <h3 className="text-base font-medium text-foreground">
                      How do I request a refund?
                    </h3>
                    <p>
                      For a purchase billed through the App Store,{" "}
                      <a
                        href="https://support.apple.com/118223"
                        className="font-medium text-foreground underline underline-offset-4 hover:text-foreground/80"
                      >
                        follow Apple’s refund instructions
                      </a>
                      .
                    </p>
                  </div>
                </div>
              </section>

              <Separator />

              <section id="credits" className="scroll-mt-24 space-y-4">
                <h2 className="text-xl font-semibold tracking-tight text-foreground">
                  Audio credits
                </h2>
                <div className="space-y-3 text-sm leading-7 text-muted-foreground">
                  <p>
                    Solem’s built-in classical and ambient soundscapes use
                    public-domain compositions, public-domain/CC0 recordings,
                    and Creative Commons audio:
                  </p>
                  <ul className="list-disc space-y-2 pl-5">
                    <li>
                      Chopin Nocturnes (Op. 55 No. 2 and Op. 62 No. 2) performed
                      by Xuan He and Luke Faulkner via{" "}
                      <a
                        href="https://musopen.org/"
                        className="font-medium text-foreground underline underline-offset-4 hover:text-foreground/80"
                      >
                        Musopen
                      </a>{" "}
                      (Public Domain / CC0).
                    </li>
                    <li>
                      Erik Satie’s <em>Gymnopédie</em> arranged and performed on
                      classical guitar by Michael Laucke (<em>Flamenco Road</em>
                      ) via Wikimedia Commons, licensed under{" "}
                      <a
                        href="https://creativecommons.org/licenses/by-sa/4.0/"
                        className="font-medium text-foreground underline underline-offset-4 hover:text-foreground/80"
                      >
                        CC BY-SA 4.0
                      </a>
                      .
                    </li>
                    <li>
                      Apple Music playlists stream directly through Apple’s
                      MusicKit framework for subscribers and are not bundled
                      with the app.
                    </li>
                  </ul>
                </div>
              </section>
            </div>
          </div>
        </div>
      </main>

      <SiteFooter current="support" />
    </div>
  );
}
