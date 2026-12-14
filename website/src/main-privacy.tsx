import "@fontsource-variable/geist";
import "./index.css";

import { StrictMode } from "react";
import { createRoot, hydrateRoot } from "react-dom/client";
import { PrivacyPage } from "@/pages/privacy-page";

const rootEl = document.getElementById("root")!;
const app = (
  <StrictMode>
    <PrivacyPage />
  </StrictMode>
);

if (rootEl.firstElementChild) {
  hydrateRoot(rootEl, app);
} else {
  createRoot(rootEl).render(app);
}
