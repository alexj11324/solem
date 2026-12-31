import path from "node:path";
import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";
import tailwindcss from "@tailwindcss/vite";

export default defineConfig({
  plugins: [react(), tailwindcss()],
  resolve: {
    alias: {
      "@": path.resolve(import.meta.dirname, "./src"),
      cn: path.resolve(import.meta.dirname, "./src/lib/utils.ts"),
    },
  },
  publicDir: false,
  build: {
    outDir: path.resolve(import.meta.dirname, "../Content/Site"),
    emptyOutDir: false,
    rollupOptions: {
      input: {
        main: path.resolve(import.meta.dirname, "index.html"),
        privacy: path.resolve(import.meta.dirname, "privacy/index.html"),
        support: path.resolve(import.meta.dirname, "support/index.html"),
        guides: path.resolve(import.meta.dirname, "guide-template.html"),
      },
    },
  },
});
