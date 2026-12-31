import { ArrowUpRight } from "lucide-react";
import { APP_STORE_URL, SiteFooter, SiteHeader } from "@/components/site-chrome";
import { Button } from "@/components/ui/button";
import { GUIDES, guidePath, type Guide } from "@/data/guides";

export function GuidePage({ guide }: { guide: Guide }) {
  return (
    <div className="min-h-screen bg-white text-foreground">
      <SiteHeader current="guide" />
      <main id="main" tabIndex={-1}>
        <section className="border-b border-border/80 bg-white py-14 sm:py-16">
          <div className="mx-auto max-w-6xl px-4 sm:px-6 lg:px-8">
            <nav className="text-sm font-medium text-muted-foreground" aria-label="Breadcrumb"><a className="hover:underline" href="/">Solem</a> / <span aria-current="page">{guide.h1}</span></nav>
            <h1 className="mt-3 max-w-3xl text-balance text-3xl font-semibold tracking-[-0.03em] sm:text-4xl">{guide.h1}</h1>
            <p className="mt-4 max-w-2xl text-base leading-relaxed text-muted-foreground">{guide.lead}</p>
            <Button size="lg" className="mt-6 rounded-full" asChild><a href={APP_STORE_URL}>Download Solem <ArrowUpRight aria-hidden="true" /></a></Button>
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
              <h2 className="text-xl font-semibold tracking-tight">Sources and setup help</h2>
              <ul className="space-y-2">{guide.references.map(ref => <li key={ref.url}><a href={ref.url} className="break-words text-sm underline underline-offset-4 hover:text-muted-foreground">{ref.label}</a></li>)}</ul>
              <p className="text-sm text-muted-foreground">Published by Aspectly Labs · <time dateTime={guide.published}>{guide.published}</time>{guide.lastModified !== guide.published && <> · Updated <time dateTime={guide.lastModified}>{guide.lastModified}</time></>}</p>
            </section>
            <section className="space-y-4 border-t border-border pt-8">
              <h2 className="text-xl font-semibold tracking-tight">More focus guides</h2>
              <ul className="space-y-3">{GUIDES.filter(other => other.slug !== guide.slug).map(other => <li key={other.slug}><a href={guidePath(other.slug)} className="font-medium underline underline-offset-4">{other.h1}</a></li>)}</ul>
              <Button size="lg" className="mt-2 rounded-full" asChild><a href={APP_STORE_URL}>Get Solem on the App Store <ArrowUpRight aria-hidden="true" /></a></Button>
            </section>
          </article>
        </div>
      </main>
      <SiteFooter current="guide" />
    </div>
  );
}
