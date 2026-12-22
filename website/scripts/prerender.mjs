import fs from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const websiteRoot = path.resolve(__dirname, "..");
const outDir = path.resolve(websiteRoot, "../Content/Site");
const ssrEntryPath = path.resolve(websiteRoot, ".ssr/entry-server.js");

const { render } = await import(pathToFileURL(ssrEntryPath).href);

const routes = [
  { key: "home", file: path.join(outDir, "index.html") },
  { key: "privacy", file: path.join(outDir, "privacy/index.html") },
  { key: "support", file: path.join(outDir, "support/index.html") },
];

for (const route of routes) {
  const template = fs.readFileSync(route.file, "utf8");
  if (!template.includes("<!--app-html-->")) {
    throw new Error(`Missing <!--app-html--> placeholder in ${route.file}`);
  }
  const rendered = render(route.key);
  const html = template.replace("<!--app-html-->", rendered);
  fs.writeFileSync(route.file, html, "utf8");
  console.log(`Prerendered ${route.key} -> ${path.relative(outDir, route.file)} (${html.length} bytes)`);
}

const staticDir = path.resolve(websiteRoot, "static");
const requiredStaticFiles = [
  "robots.txt",
  "sitemap.xml",
  "llms.txt",
  "404.html",
  "media/iphone-bezel.webp",
  "media/og-card.png",
];

for (const fileName of requiredStaticFiles) {
  const srcPath = path.join(staticDir, fileName);
  const destPath = path.join(outDir, fileName);
  if (!fs.existsSync(srcPath)) {
    throw new Error(`Missing required static SEO/AEO file: ${srcPath}`);
  }
  fs.mkdirSync(path.dirname(destPath), { recursive: true });
  fs.copyFileSync(srcPath, destPath);
  const size = fs.statSync(destPath).size;
  console.log(`Copied static ${fileName} -> ${path.relative(outDir, destPath)} (${size} bytes)`);
}
