import { Mail } from "lucide-react";
import { SiteFooter, SiteHeader } from "@/components/site-chrome";
import { Button } from "@/components/ui/button";
import { Separator } from "@/components/ui/separator";

const TOC = [
  { href: "#focus-records", label: "Focus records and sync" },
  { href: "#purchases", label: "Purchases and subscriptions" },
  { href: "#artwork-requests", label: "Artwork and website requests" },
  { href: "#support-protection", label: "Support and data protection" },
  { href: "#retention", label: "Retention and your choices" },
];

export function PrivacyPage() {
  return (
    <div className="min-h-screen bg-white text-foreground">
      <SiteHeader current="privacy" />

      <main id="main" tabIndex={-1}>
        <section className="border-b border-border/80 bg-white py-14 sm:py-16">
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <p className="text-sm font-medium text-muted-foreground">
              Legal · Privacy
            </p>
            <h1 className="mt-3 text-3xl font-semibold tracking-[-0.03em] text-foreground sm:text-4xl">
              Privacy Policy
            </h1>
            <p className="mt-3 max-w-2xl text-base leading-relaxed text-muted-foreground">
              Solem is a focus timer from Aspectly Labs. This policy explains
              how Aspectly Labs handles information for Solem and how to make a
              privacy request.
            </p>
            <p className="mt-4 text-xs text-muted-foreground">
              Last updated{" "}
              <time dateTime="2026-12-21">December 21, 2026</time>
            </p>
          </div>
        </section>

        <div className="mx-auto max-w-6xl px-4 py-12 sm:px-6 lg:px-8 lg:py-16">
          <div className="grid grid-cols-1 gap-12 lg:grid-cols-12">
            <aside
              className="space-y-8 lg:col-span-4 lg:sticky lg:top-24 lg:self-start"
              aria-label="On this page"
            >
              <div>
                <p className="text-xs font-semibold text-foreground">
                  On this page
                </p>
                <nav
                  className="mt-3 flex flex-col gap-1"
                  aria-label="Privacy policy sections"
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
                  Privacy requests
                </h2>
                <p className="mt-1.5 text-sm leading-relaxed text-muted-foreground">
                  Questions about personal data, access, correction, or
                  deletion? Email Aspectly Labs directly.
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
              <section id="focus-records" className="scroll-mt-24 space-y-4">
                <h2 className="text-xl font-semibold tracking-tight text-foreground">
                  Focus records and sync
                </h2>
                <div className="space-y-4 text-sm leading-7 text-muted-foreground">
                  <p>
                    You can use Solem without creating an account. Solem stores
                    your timer state, preferences, session history, and
                    achievements on your device to resume sessions and show your
                    progress. The app and its widget use shared storage on your
                    device for the current timer display and cached artwork.
                    Solem does not upload your focus history or achievements to
                    its servers. Your device’s backup settings may affect
                    whether app data is included in a backup.
                  </p>
                  <p>
                    When iCloud Drive is available, Solem syncs completed focus
                    records, tags, and preferences through your private iCloud
                    storage. The running timer stays on your device. Manage
                    iCloud Drive and its stored data in Apple Account settings.
                  </p>
                  <p>
                    If you enable Apple Health for mindfulness practice and
                    grant permission, Solem saves new local focus time as
                    Mindful Minutes, excluding breaks and pauses. Solem does not
                    read health data. Pending writes and the Health setting stay
                    on your device, separate from the iCloud Drive library. Turn
                    off future writes in Solem and manage saved entries and
                    permissions in Health.
                  </p>
                  <p>
                    If you connect Apple Music and grant Media &amp; Apple Music
                    permission, Solem reads your playlist titles and catalog
                    focus playlists locally on your device so you can play music
                    during focus sessions. Solem does not upload or share your
                    Apple Music library data.
                  </p>
                  <p>
                    With your permission, Solem schedules local timer alerts,
                    optional daily focus reminders, system countdown alarms
                    (AlarmKit on iOS 26+), and trial reminders on your device.
                    If your free trial is set to renew and more than 48 hours
                    remain, Solem uses the trial end date to schedule a reminder
                    for 48 hours before it ends. You can turn off notifications,
                    alarms, and Live Activities in your device settings.
                  </p>
                  <p>
                    Starting in Solem 1.2, if you grant notification permission,
                    Solem registers your Apple Push Notification service (APNs)
                    device token with Aspectly Labs’ Cloudflare Workers and D1
                    service so we can deliver app notifications. Alongside the
                    device token, Solem sends your app environment, preferred
                    language/locale, time zone, app and OS version, Solem Pro
                    membership status, total completed session count, and your
                    in-app{" "}
                    <strong className="font-medium text-foreground">
                      Product Updates &amp; Offers
                    </strong>{" "}
                    preference. This preference is off by default; granting iOS
                    notification permission does not opt you in to promotional
                    notifications. Promotional notifications are sent only to
                    devices with that in-app toggle enabled, and turning it off
                    in Solem Settings excludes your device from promotional
                    pushes. Solem does not link your device token to your name
                    or email address and does not use it to track you across
                    other companies’ apps or websites.
                  </p>
                  <p>
                    If enabled, Live Activities can show your current timer on
                    the Lock Screen and on supported system displays. When you
                    share a focus card, Solem creates the image on your device.
                    The destination you choose in the Apple share sheet handles
                    the copy you send.
                  </p>
                </div>
              </section>

              <Separator />

              <section id="purchases" className="scroll-mt-24 space-y-4">
                <h2 className="text-xl font-semibold tracking-tight text-foreground">
                  Purchases and subscriptions
                </h2>
                <div className="space-y-4 text-sm leading-7 text-muted-foreground">
                  <p>
                    Apple handles App Store billing and your payment details.
                    Solem uses RevenueCat to check purchase status, verify
                    purchases, unlock and restore Solem Pro, and view purchase
                    and subscription reports. The RevenueCat SDK creates a
                    random app user identifier and sends it when Solem checks
                    purchase status, including before you make a purchase.
                    RevenueCat receives App Store transaction information, such
                    as the products you bought, purchase dates, and subscription
                    status, when it checks or restores purchases. Solem does not
                    send your name or email address to RevenueCat as part of
                    that process.
                  </p>
                  <p>
                    <a
                      href="https://www.apple.com/legal/privacy/"
                      className="font-medium text-foreground underline underline-offset-4 hover:text-foreground/80"
                    >
                      Apple’s privacy policy
                    </a>{" "}
                    and{" "}
                    <a
                      href="https://www.revenuecat.com/privacy"
                      className="font-medium text-foreground underline underline-offset-4 hover:text-foreground/80"
                    >
                      RevenueCat’s privacy policy
                    </a>{" "}
                    describe how they handle data. Solem does not use purchase
                    or focus information for advertising or track you across
                    other companies’ apps and websites.
                  </p>
                </div>
              </section>

              <Separator />

              <section id="artwork-requests" className="scroll-mt-24 space-y-4">
                <h2 className="text-xl font-semibold tracking-tight text-foreground">
                  Artwork and website requests
                </h2>
                <div className="space-y-4 text-sm leading-7 text-muted-foreground">
                  <p>
                    Solem connects to Cloudflare Pages to check for theme and
                    award updates and download artwork. Cloudflare also hosts
                    this website. Cloudflare receives standard request
                    information, which can include your IP address, the time of
                    the request, the requested file or page, and information
                    about your browser or app. It processes this information to
                    deliver and secure the service. The artwork requests do not
                    include your focus history. See{" "}
                    <a
                      href="https://www.cloudflare.com/privacypolicy/"
                      className="font-medium text-foreground underline underline-offset-4 hover:text-foreground/80"
                    >
                      Cloudflare’s privacy policy
                    </a>
                    .
                  </p>
                </div>
              </section>

              <Separator />

              <section
                id="support-protection"
                className="scroll-mt-24 space-y-4"
              >
                <h2 className="text-xl font-semibold tracking-tight text-foreground">
                  Support and data protection
                </h2>
                <div className="space-y-4 text-sm leading-7 text-muted-foreground">
                  <p>
                    If you email us, we receive your email address, your
                    message, and anything you choose to attach. We use this
                    information to respond, troubleshoot, and handle your
                    request.
                  </p>
                  <p>
                    We require service providers that process personal data on
                    our behalf to protect it to the same standard described in
                    this policy and required by Apple’s App Review Guidelines.
                  </p>
                </div>
              </section>

              <Separator />

              <section id="retention" className="scroll-mt-24 space-y-4">
                <h2 className="text-xl font-semibold tracking-tight text-foreground">
                  Retention and your choices
                </h2>
                <div className="space-y-4 text-sm leading-7 text-muted-foreground">
                  <ul className="list-disc space-y-3 pl-5">
                    <li>
                      <strong className="font-medium text-foreground">
                        On your device.
                      </strong>{" "}
                      Settings and session history remain on your device while
                      Solem is installed. Choose{" "}
                      <strong className="font-medium text-foreground">
                        Delete App
                      </strong>{" "}
                      in iOS or iPadOS to remove local app data. Offloading
                      preserves app data. Manage iCloud copies, Health entries,
                      backups, and shared images separately.
                    </li>
                    <li>
                      <strong className="font-medium text-foreground">
                        Purchases.
                      </strong>{" "}
                      RevenueCat stores purchase records to check access,
                      restore purchases, and report on purchases. To request
                      deletion of identifiable RevenueCat records, email us. We
                      may ask for enough information to locate and verify the
                      record. You can manage subscriptions and request access to
                      Apple Account data through Apple.
                    </li>
                    <li>
                      <strong className="font-medium text-foreground">
                        Network and support records.
                      </strong>{" "}
                      Cloudflare retains request data according to its service
                      settings and policies. We keep support messages for as
                      long as reasonably needed to respond, resolve related
                      issues, or meet legal obligations.
                    </li>
                  </ul>
                  <p>
                    Use the device’s settings to withdraw notification
                    permission at any time. To ask about personal data we hold,
                    request access, correction, or deletion, or withdraw consent
                    where applicable, email{" "}
                    <a
                      href="mailto:support@getsolem.com"
                      className="font-medium text-foreground underline underline-offset-4 hover:text-foreground/80"
                    >
                      support@getsolem.com
                    </a>
                    .
                  </p>
                </div>
              </section>
            </div>
          </div>
        </div>
      </main>

      <SiteFooter current="privacy" />
    </div>
  );
}
