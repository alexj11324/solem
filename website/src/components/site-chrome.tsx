import { Button } from "@/components/ui/button";
import { Separator } from "@/components/ui/separator";
import { cn } from "@/lib/utils";

type PageKey = "home" | "support" | "privacy" | "guide";

export const APP_STORE_URL = "https://apps.apple.com/app/id6846309214?ct=website&mt=8";

export function SiteHeader({ current }: { current: PageKey }) {
  const prefix = current === "home" ? "" : "/";
  const navItems: Array<{ label: string; href: string; active?: boolean }> = [
    { label: "Features", href: `${prefix}#features` },
    { label: "Themes", href: `${prefix}#themes` },
    { label: "Achievements", href: `${prefix}#achievements` },
    { label: "Pricing", href: `${prefix}#pricing` },
    { label: "Support", href: "/support/", active: current === "support" },
    { label: "Privacy", href: "/privacy/", active: current === "privacy" },
  ];

  return (
    <>
      <a
        href="#main"
        className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-50 focus:rounded-md focus:bg-primary focus:px-3 focus:py-2 focus:text-sm focus:font-medium focus:text-primary-foreground focus:shadow-md"
      >
        Skip to content
      </a>
      <header className="sticky top-0 z-40 border-b border-border/80 bg-white">
        <div className="mx-auto flex h-14 max-w-6xl items-center justify-between gap-4 px-4 sm:px-6 lg:px-8">
          <a
            href="/"
            aria-label="Solem home"
            className="inline-flex items-center gap-2.5 text-sm font-semibold tracking-tight text-foreground"
          >
            <img
              src="/media/home-icon.webp"
              width={26}
              height={26}
              alt=""
              className="size-[26px] rounded-[6px] ring-1 ring-black/10"
            />
            <span className="text-[15px]">Solem</span>
          </a>

          <nav
            className="hidden items-center gap-1 md:flex"
            aria-label="Main navigation"
          >
            {navItems.map((item) => (
              <Button
                key={item.label}
                variant="ghost"
                size="sm"
                asChild
                className={cn(
                  "text-muted-foreground hover:text-foreground",
                  item.active && "bg-secondary text-foreground font-medium"
                )}
              >
                <a
                  href={item.href}
                  aria-current={item.active ? "page" : undefined}
                >
                  {item.label}
                </a>
              </Button>
            ))}
          </nav>

          <Button size="sm" className="h-10 rounded-full px-4" asChild>
            <a href={APP_STORE_URL} aria-label="Download Solem on the App Store">Download</a>
          </Button>
        </div>
      </header>
    </>
  );
}

export function SiteFooter({ current }: { current: PageKey }) {
  const prefix = current === "home" ? "" : "/";

  return (
    <footer className="border-t border-border/80 bg-white">
      <div className="mx-auto max-w-6xl px-4 py-12 sm:px-6 lg:px-8 lg:py-16">
        <div className="flex flex-col justify-between gap-10 md:flex-row">
          <div className="max-w-xs space-y-3">
            <a
              href="/"
              aria-label="Solem home"
              className="inline-flex items-center gap-2.5 text-sm font-semibold tracking-tight text-foreground"
            >
              <img
                src="/media/home-icon.webp"
                width={24}
                height={24}
                alt=""
                className="size-6 rounded-[6px] ring-1 ring-black/10"
              />
              <span>Solem</span>
            </a>
            <p className="text-sm leading-relaxed text-muted-foreground">
              A focus timer for iPhone and iPad.
            </p>
          </div>

          <div className="flex flex-wrap gap-12 sm:gap-20">
            <nav className="flex flex-col gap-2.5" aria-label="Product links">
              <p className="text-xs font-semibold text-foreground">Product</p>
              <a
                href={APP_STORE_URL}
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                Download on the App Store
              </a>
              <a
                href={`${prefix}#features`}
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                Features
              </a>
              <a
                href={`${prefix}#film`}
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                Film
              </a>
              <a
                href={`${prefix}#themes`}
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                14 Themes
              </a>
              <a
                href={`${prefix}#achievements`}
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                Achievements
              </a>
              <a
                href={`${prefix}#pricing`}
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                Pricing
              </a>
            </nav>

            <nav className="flex flex-col gap-2.5" aria-label="Resources links">
              <p className="text-xs font-semibold text-foreground">Resources</p>
              <a
                href="/support/"
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                Support
              </a>
              <a
                href="/privacy/"
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                Privacy Policy
              </a>
              <a
                href="https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                Terms of Use
              </a>
              <a
                href="mailto:support@getsolem.com"
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                Contact
              </a>
            </nav>
          </div>
        </div>

        <Separator className="my-8" />

        <div className="flex flex-col gap-2 text-xs text-muted-foreground lg:flex-row lg:justify-between">
          <p>© 2026 Aspectly Labs. All rights reserved.</p>
          <p>Apple, the Apple logo, iPhone, iPad, and Apple Music are trademarks of Apple Inc. App Store is a service mark of Apple Inc.</p>
        </div>
      </div>
    </footer>
  );
}
