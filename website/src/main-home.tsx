import "@fontsource-variable/geist";
import "./index.css";

import { StrictMode } from "react";
import { createRoot, hydrateRoot } from "react-dom/client";
import { HomePage } from "@/pages/home-page";

const rootEl = document.getElementById("root")!;
const app = (
  <StrictMode>
    <HomePage />
  </StrictMode>
);

if (rootEl.firstElementChild) {
  hydrateRoot(rootEl, app);
} else {
  createRoot(rootEl).render(app);
}
