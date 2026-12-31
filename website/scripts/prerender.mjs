import fs from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { GUIDE_OUTPUT_MARKER, pruneGeneratedGuides } from "./guide-output.mjs";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const websiteRoot = path.resolve(__dirname, "..");
const outDir = path.resolve(websiteRoot, "../Content/Site");
const ssrEntryPath = path.resolve(websiteRoot, ".ssr/entry-server.js");

const { render, renderGuide, GUIDES } = await import(pathToFileURL(ssrEntryPath).href);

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

// Guide output is finite, static and generated from the same registry as homepage links.
const origin = "https://getsolem.com";
const templatePath = path.join(outDir, "guide-template.html");
const guideTemplate = fs.readFileSync(templatePath, "utf8");
if (!guideTemplate.includes("<!--guide-meta-->") || !guideTemplate.includes("<!--app-html-->")) throw new Error("Guide template placeholders missing");
const escape = value => value.replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;").replaceAll('"', "&quot;").replaceAll("'", "&#39;");
const slugs = new Set();
const sitemapFile = path.join(outDir, "sitemap.xml");
const llmsFile = path.join(outDir, "llms.txt");
let sitemap = fs.readFileSync(sitemapFile, "utf8");
let llms = fs.readFileSync(llmsFile, "utf8");
for (const guide of GUIDES) {
  if (!/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(guide.slug) || slugs.has(guide.slug)) throw new Error("Invalid guide slug");
  slugs.add(guide.slug);
  const url = `${origin}/${guide.slug}/`;
  const meta = `${GUIDE_OUTPUT_MARKER}\n<title>${escape(guide.title)}</title>
<meta name="description" content="${escape(guide.description)}" />
<link rel="canonical" href="${url}" />
<meta property="og:type" content="article" />
<meta property="og:site_name" content="Solem" />
<meta property="og:title" content="${escape(guide.title)}" />
<meta property="og:description" content="${escape(guide.description)}" />
<meta property="og:url" content="${url}" />
<meta property="og:image" content="${origin}/media/og-card.png" />
<meta name="twitter:card" content="summary_large_image" />
<meta name="twitter:title" content="${escape(guide.title)}" />
<meta name="twitter:description" content="${escape(guide.description)}" />
<meta name="twitter:image" content="${origin}/media/og-card.png" />
<script type="application/ld+json">${JSON.stringify({"@context":"https://schema.org","@graph":[{"@type":"Article","@id":`${url}#article`,headline:guide.h1,description:guide.description,url,datePublished:guide.published,dateModified:guide.lastModified,inLanguage:"en",image:`${origin}/media/og-card.png`,author:{"@type":"Organization",name:"Aspectly Labs",url:origin},publisher:{"@type":"Organization",name:"Aspectly Labs",url:origin},mainEntityOfPage:{"@type":"WebPage","@id":url}},{"@type":"BreadcrumbList",itemListElement:[{"@type":"ListItem",position:1,name:"Solem",item:origin+"/"},{"@type":"ListItem",position:2,name:guide.h1,item:url}]}]}).replaceAll("<","\\u003c")}</script>`;
  const directory = path.join(outDir, guide.slug);
  fs.mkdirSync(directory, { recursive: true });
  fs.writeFileSync(path.join(directory, "index.html"), guideTemplate.replace("<!--guide-meta-->", meta).replace("<!--app-html-->", renderGuide(guide)), "utf8");
  sitemap = sitemap.replace("</urlset>", `  <url>\n    <loc>${url}</loc>\n    <lastmod>${guide.lastModified}</lastmod>\n  </url>\n</urlset>`);
  llms += `\n- [${guide.h1}](${url}): ${guide.description}\n`;
  console.log(`Prerendered guide ${guide.slug}`);
}
fs.writeFileSync(sitemapFile, sitemap, "utf8");
fs.writeFileSync(llmsFile, llms, "utf8");
fs.unlinkSync(templatePath);
pruneGeneratedGuides(outDir, slugs);
