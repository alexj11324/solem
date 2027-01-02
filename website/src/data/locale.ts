export type Locale = "en" | "zh-Hant";
export const locales = ["en", "zh-Hant"] as const;
export const homePath = (locale: Locale) => locale === "en" ? "/" : "/zh-Hant/";
export const localeFromPath = (path: string): Locale => path === "/zh-Hant" || path.startsWith("/zh-Hant/") ? "zh-Hant" : "en";
export const localizedGuidePath = (slug: string, locale: Locale) => locale === "en" ? `/${slug}/` : `/zh-Hant/${slug}/`;
export const pairedGuideSlugs = ["offline-pomodoro-timer", "pomodoro-timer-widgets", "pomodoro-timer-silent-mode", "pomodoro-timer-25-5-vs-50-10"] as const;
export const isPairedGuide = (slug: string) => pairedGuideSlugs.some(candidate => candidate === slug);
export type Alternate = { locale: Locale; href: string };
export function alternateFor(locale: Locale, slug?: string): Alternate | undefined {
  const target = locale === "en" ? "zh-Hant" : "en";
  if (slug && !isPairedGuide(slug)) return undefined;
  return { locale: target, href: slug ? localizedGuidePath(slug, target) : homePath(target) };
}
export const translate = (locale: Locale, en: string, zh: string) => locale === "zh-Hant" ? zh : en;
