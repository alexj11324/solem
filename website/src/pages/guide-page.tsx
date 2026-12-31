import { ArrowUpRight } from "lucide-react";
import { APP_STORE_URL, SiteFooter, SiteHeader } from "@/components/site-chrome";
import { Button } from "@/components/ui/button";
import { guidesForLocale, guidePath, type Guide } from "@/data/guides";

import { homePath, translate } from "@/data/locale";

export function GuidePage({ guide }: { guide: Guide }) {
  const locale = guide.locale ?? "en";
  const t = (en:string, zh:string) => translate(locale,en,zh);
  return (
    <div className="min-h-screen bg-white text-foreground">
      <SiteHeader current="guide" locale={locale} guideSlug={guide.slug} />
      <main id="main" tabIndex={-1}>
        <section className="border-b border-border/80 bg-white py-14 sm:py-16">
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <nav className="text-sm font-medium text-muted-foreground" aria-label={t("Breadcrumb","頁面導航")}><a className="hover:underline" href={homePath(locale)}>Solem</a> / <span aria-current="page">{guide.h1}</span></nav>
            <h1 className="mt-3 max-w-3xl text-balance text-3xl font-semibold tracking-[-0.03em] sm:text-4xl">{guide.h1}</h1>
            <p className="mt-4 max-w-2xl text-base leading-relaxed text-muted-foreground">{guide.lead}</p>
            <Button size="lg" className="mt-6 rounded-full" asChild><a href={APP_STORE_URL}>{t("Download Solem","下載 Solem")} <ArrowUpRight aria-hidden="true" /></a></Button>
          </div>
        </section>
        <div className="mx-auto max-w-6xl px-4 py-12 sm:px-6 lg:px-8 lg:py-16">
          <article className="max-w-3xl space-y-10">
            {guide.sections.map((section) => <section key={section.heading} className="space-y-4">
              <h2 className="text-xl font-semibold tracking-tight">{section.heading}</h2>
              {section.paragraphs.map(p => <p key={p} className="leading-7 text-muted-foreground">{p}</p>)}
              {section.steps && <ol className="list-decimal space-y-3 pl-6 leading-7 text-muted-foreground">{section.steps.map(step => <li key={step}>{step}</li>)}</ol>}
            </section>)}
            <section className="space-y-3 border-t border-border pt-8">
              <h2 className="text-xl font-semibold tracking-tight">{t("Sources and setup help","參考資料與設定說明")}</h2>
              <ul className="space-y-2">{guide.references.map(ref => <li key={ref.url}><a href={ref.url} hrefLang={ref.url.startsWith("/support") || ref.url.startsWith("/privacy") ? "en" : undefined} className="break-words text-sm underline underline-offset-4 hover:text-muted-foreground">{ref.label}</a></li>)}</ul>
              <p className="text-sm text-muted-foreground">{t("Published by Aspectly Labs","Aspectly Labs 發布")} · <time dateTime={guide.published}>{guide.published}</time>{guide.lastModified !== guide.published && <> · {t("Updated","更新於")} <time dateTime={guide.lastModified}>{guide.lastModified}</time></>}</p>
            </section>
            <section className="space-y-4 border-t border-border pt-8">
              <h2 className="text-xl font-semibold tracking-tight">{t("More focus guides","其他專注指南")}</h2>
              <ul className="space-y-3">{guidesForLocale(locale).filter(other => other.slug !== guide.slug).map(other => <li key={other.slug}><a href={guidePath(other.slug,locale)} className="font-medium underline underline-offset-4">{other.h1}</a></li>)}</ul>
              <Button size="lg" className="mt-2 rounded-full" asChild><a href={APP_STORE_URL}>{t("Get Solem on the App Store","在 App Store 取得 Solem")} <ArrowUpRight aria-hidden="true" /></a></Button>
            </section>
          </article>
        </div>
      </main>
      <SiteFooter current="guide" locale={locale} guideSlug={guide.slug} />
    </div>
  );
}
