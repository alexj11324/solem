import "@fontsource-variable/geist";
import "./index.css";

import { StrictMode } from "react";
import { createRoot, hydrateRoot } from "react-dom/client";
import { SupportPage } from "@/pages/support-page";

const rootEl = document.getElementById("root")!;
const app = (
  <StrictMode>
    <SupportPage />
  </StrictMode>
);

if (rootEl.firstElementChild) {
  hydrateRoot(rootEl, app);
} else {
  createRoot(rootEl).render(app);
}
