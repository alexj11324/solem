import { StrictMode } from "react";
import { renderToString } from "react-dom/server";
import { HomePage } from "@/pages/home-page";
import { PrivacyPage } from "@/pages/privacy-page";
import { GuidePage } from "@/pages/guide-page";
import { GUIDES, type Guide } from "@/data/guides";
import { SupportPage } from "@/pages/support-page";

export type RouteKey = "home" | "privacy" | "support";

export function render(route: RouteKey): string {
  switch (route) {
    case "home":
      return renderToString(
        <StrictMode>
          <HomePage />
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

export { GUIDES };
export function renderGuide(guide: Guide): string {
  return renderToString(<StrictMode><GuidePage guide={guide} /></StrictMode>);
}
