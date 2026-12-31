import "@fontsource-variable/geist";
import "./index.css";
import { StrictMode } from "react";
import { createRoot, hydrateRoot } from "react-dom/client";
import { GuidePage } from "@/pages/guide-page";
import { findGuide } from "@/data/guides";

const root = document.getElementById("root")!;
const guide = findGuide(window.location.pathname.endsWith("/") ? window.location.pathname : `${window.location.pathname}/`);
if (!guide) throw new Error("Unknown guide");
const app = <StrictMode><GuidePage guide={guide} /></StrictMode>;
if (root.firstElementChild) hydrateRoot(root, app);
else createRoot(root).render(app);
