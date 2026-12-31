import { StrictMode } from "react";
import { renderToString } from "react-dom/server";
import { HomePage } from "@/pages/home-page";
import { PrivacyPage } from "@/pages/privacy-page";
import { GuidePage } from "@/pages/guide-page";
import { GUIDES, ZH_GUIDES, type Guide } from "@/data/guides";
import { SupportPage } from "@/pages/support-page";

import type { Locale } from "@/data/locale";
export { homePath, localizedGuidePath, isPairedGuide } from "@/data/locale";
export { ZH_FAQ } from "@/data/home-zh-Hant";
export type RouteKey = "home" | "privacy" | "support";

export function render(route: RouteKey, locale: Locale = "en"): string {
  switch (route) {
    case "home":
      return renderToString(
        <StrictMode>
          <HomePage locale={locale} />
        </StrictMode>
      );
    case "privacy":
      return renderToString(
        <StrictMode>
          <PrivacyPage />
        </StrictMode>
      );
    case "support":
      return renderToString(
        <StrictMode>
          <SupportPage />
        </StrictMode>
      );
  }
}

export { GUIDES, ZH_GUIDES };
export function renderGuide(guide: Guide): string {
  return renderToString(<StrictMode><GuidePage guide={guide} /></StrictMode>);
}
