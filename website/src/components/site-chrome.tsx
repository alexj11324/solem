import { Button } from "@/components/ui/button";
import { Separator } from "@/components/ui/separator";
import { cn } from "@/lib/utils";
import { Menu } from "lucide-react";
import { alternateFor, homePath, translate, type Locale } from "@/data/locale";

type PageKey = "home" | "support" | "privacy" | "guide";

export const APP_STORE_URL = "https://apps.apple.com/app/id6846309214?ct=website&mt=8";

type ChromeProps = { current: PageKey; locale?: Locale; guideSlug?: string };
function LocaleLink({locale,current,guideSlug}:ChromeProps & {locale:Locale}) {
  const target = current === "home" || current === "guide" ? alternateFor(locale,guideSlug) : undefined;
  const fallback = locale === "en" ? "zh-Hant" : "en";
  const href = target?.href ?? homePath(fallback);
  const targetLocale = target?.locale ?? fallback;
  const label = targetLocale === "en" ? (target ? "English" : "English home") : (target ? "繁體中文" : "繁中首頁");
  return <a href={href} hrefLang={targetLocale} lang={targetLocale} className="inline-flex min-h-11 items-center whitespace-nowrap text-xs font-medium text-muted-foreground underline-offset-4 hover:underline">{label}</a>;
}
export function SiteHeader({ current, locale = "en", guideSlug }: ChromeProps) {
  const t = (en:string,zh:string)=>translate(locale,en,zh);
  const prefix = current === "home" ? "" : homePath(locale);
  const navItems: Array<{ label: string; href: string; active?: boolean }> = [
    { label: t("Features","功能"), href: `${prefix}#features` },
    { label: t("Themes","主題"), href: `${prefix}#themes` },
    { label: t("Achievements","成就"), href: `${prefix}#achievements` },
    { label: t("Pricing","價格"), href: `${prefix}#pricing` },
    { label: t("Support","支援（英文）"), href: "/support/", active: current === "support" },
    { label: t("Privacy","隱私權（英文）"), href: "/privacy/", active: current === "privacy" },
  ];

  return (
    <>
      <a
        href="#main"
        className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-50 focus:rounded-md focus:bg-primary focus:px-3 focus:py-2 focus:text-sm focus:font-medium focus:text-primary-foreground focus:shadow-md"
      >
        {t("Skip to content","跳至主要內容")}
      </a>
      <header className="sticky top-0 z-40 border-b border-border/80 bg-white">
        <div className="mx-auto flex h-14 max-w-6xl items-center justify-between gap-2 px-3 sm:gap-4 sm:px-6 lg:px-8">
          <a
            href={homePath(locale)}
            aria-label={t("Solem home","Solem 首頁")}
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
            className="hidden items-center gap-1 lg:flex"
            aria-label={t("Main navigation","主要導航")}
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
                  hrefLang={item.href.startsWith("/support/") || item.href.startsWith("/privacy/") ? "en" : undefined}
                  aria-current={item.active ? "page" : undefined}
                >
                  {item.label}
                </a>
              </Button>
            ))}
          </nav>

          <div className="flex shrink-0 items-center gap-2 sm:gap-3">
            <details className="lg:hidden">
              <summary aria-label={t("Open navigation","開啟導航")} className="grid size-10 cursor-pointer list-none place-items-center rounded-md hover:bg-secondary [&::-webkit-details-marker]:hidden">
                <Menu aria-hidden="true" className="size-5" />
              </summary>
              <nav aria-label={t("Mobile navigation","行動版導航")} className="absolute top-14 right-3 z-50 flex w-56 max-w-[calc(100vw-1.5rem)] flex-col rounded-lg border border-border bg-white p-2 shadow-lg sm:right-6">
                {navItems.map(item=><a key={item.href} href={item.href} hrefLang={item.href.startsWith("/support/") || item.href.startsWith("/privacy/") ? "en" : undefined} aria-current={item.active?"page":undefined} onClick={event=>event.currentTarget.closest("details")?.removeAttribute("open")} className="flex min-h-11 items-center rounded px-3 text-sm font-medium text-foreground hover:bg-secondary">{item.label}</a>)}
              </nav>
            </details>
            <LocaleLink current={current} locale={locale} guideSlug={guideSlug} />
            <Button size="sm" className="h-10 rounded-full px-3 sm:px-4" asChild>
              <a href={APP_STORE_URL} aria-label={t("Download Solem on the App Store","在 App Store 下載 Solem")}>{t("Download","下載")}</a>
            </Button>
          </div>
        </div>
      </header>
    </>
  );
}

export function SiteFooter({ current, locale = "en", guideSlug }: ChromeProps) {
  const t = (en:string,zh:string)=>translate(locale,en,zh);
  const prefix = current === "home" ? "" : homePath(locale);

  return (
    <footer className="border-t border-border/80 bg-white">
      <div className="mx-auto max-w-6xl px-4 py-12 sm:px-6 lg:px-8 lg:py-16">
        <div className="flex flex-col justify-between gap-10 md:flex-row">
          <div className="max-w-xs space-y-3">
            <a
              href={homePath(locale)}
              aria-label={t("Solem home","Solem 首頁")}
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
              {t("A focus timer for iPhone and iPad.","iPhone 與 iPad 的番茄鐘及專注計時器。")}
            </p>
          </div>

          <div className="flex flex-wrap gap-12 sm:gap-20">
            <nav className="flex flex-col gap-2.5" aria-label={t("Product links","產品連結")}>
              <p className="text-xs font-semibold text-foreground">{t("Product","產品")}</p>
              <a
                href={APP_STORE_URL}
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                {t("Download on the App Store","在 App Store 下載")}
              </a>
              <a
                href={`${prefix}#features`}
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                {t("Features","功能")}
              </a>
              <a
                href={`${prefix}#film`}
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                {t("Film","影片")}
              </a>
              <a
                href={`${prefix}#themes`}
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                {t("14 Themes","14 種主題")}
              </a>
              <a
                href={`${prefix}#achievements`}
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                {t("Achievements","成就")}
              </a>
              <a
                href={`${prefix}#pricing`}
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                {t("Pricing","價格")}
              </a>
            </nav>

            <nav className="flex flex-col gap-2.5" aria-label={t("Resources links","資源連結")}>
              <p className="text-xs font-semibold text-foreground">{t("Resources","資源")}</p>
              <a
                href="/support/" hrefLang="en"
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                {t("Support","支援（英文）")}
              </a>
              <a
                href="/privacy/" hrefLang="en"
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                {t("Privacy Policy","隱私權政策（英文）")}
              </a>
              <a
                href="https://www.apple.com/legal/internet-services/itunes/dev/stdeula/" hrefLang="en"
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                {t("Terms of Use","使用條款（英文）")}
              </a>
              <a
                href="mailto:support@getsolem.com"
                className="text-sm text-muted-foreground transition-colors hover:text-foreground"
              >
                {t("Contact","聯絡我們")}
              </a>
            </nav>
          </div>
        </div>

        <div className="mt-5"><LocaleLink current={current} locale={locale} guideSlug={guideSlug} /></div>
        <Separator className="my-8" />

        <div className="flex flex-col gap-2 text-xs text-muted-foreground lg:flex-row lg:justify-between">
          <p>{t("© 2026 Aspectly Labs. All rights reserved.","© 2026 Aspectly Labs。保留所有權利。")}</p>
          <p>{t("Apple, the Apple logo, iPhone, iPad, and Apple Music are trademarks of Apple Inc. App Store is a service mark of Apple Inc.","Apple、Apple 標誌、iPhone、iPad 與 Apple Music 為 Apple Inc. 的商標。App Store 為 Apple Inc. 的服務標章。")}</p>
        </div>
      </div>
    </footer>
  );
}
