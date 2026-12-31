import fs from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { GUIDE_OUTPUT_MARKER, pruneGeneratedGuides } from "./guide-output.mjs";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const websiteRoot = path.resolve(__dirname, "..");
const outDir = path.resolve(websiteRoot, "../Content/Site");
const ssrEntryPath = path.resolve(websiteRoot, ".ssr/entry-server.js");
const { render, renderGuide, GUIDES, ZH_GUIDES, ZH_FAQ, homePath, localizedGuidePath, isPairedGuide } = await import(pathToFileURL(ssrEntryPath).href);
const origin = "https://getsolem.com";
const escape = value => value.replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;").replaceAll('"', "&quot;").replaceAll("'", "&#39;");
const json = object => JSON.stringify(object).replaceAll("<","\\u003c");
const alternateEntries = (slug) => !slug || isPairedGuide(slug) ? [
  ["en",origin+(slug?localizedGuidePath(slug,"en"):homePath("en"))],
  ["zh-Hant",origin+(slug?localizedGuidePath(slug,"zh-Hant"):homePath("zh-Hant"))],
  ["x-default",origin+(slug?localizedGuidePath(slug,"en"):homePath("en"))],
] : [];
const alternateMarkup = slug => alternateEntries(slug).map(([lang,url])=>`<link rel="alternate" hreflang="${lang}" href="${url}" />`).join("\n");
const xmlAlternates = slug => alternateEntries(slug).map(([lang,url])=>`    <xhtml:link rel="alternate" hreflang="${lang}" href="${url}" />\n`).join("");
const writePage = (route,html) => { const file=path.join(outDir,route,"index.html");fs.mkdirSync(path.dirname(file),{recursive:true});fs.writeFileSync(file,html,"utf8"); };
function inject(template,markup) {
  if (!template.includes("<!--app-html-->")) throw new Error("Missing page placeholder");
  return template.replace("<!--app-html-->",markup);
}
const baseHome = fs.readFileSync(path.join(outDir,"index.html"),"utf8");
const zhHomeUrl=origin+homePath("zh-Hant");
const zhTitle="Solem｜iPhone、iPad 專注計時器與極簡番茄鐘";
const zhDescription="免費在 iPhone 和 iPad 使用番茄鐘；無需帳號，支援 5 至 180 分鐘倒數、15 種離線聲景、小工具及動態島。";
const zhGraph = {
  "@context":"https://schema.org",
  "@graph":[
    {"@type":"Organization","@id":origin+"/#organization",name:"Aspectly Labs",url:origin+"/",email:"support@getsolem.com"},
    {"@type":"WebPage","@id":zhHomeUrl+"#webpage",url:zhHomeUrl,name:zhTitle,description:zhDescription,inLanguage:"zh-Hant",isPartOf:{"@id":origin+"/#website"},about:{"@id":origin+"/#app"}},
    {"@type":["SoftwareApplication","MobileApplication"],"@id":origin+"/#app",name:"Solem 專注計時器與極簡番茄鐘",description:zhDescription,inLanguage:"zh-Hant",applicationCategory:"ProductivityApplication",operatingSystem:"iOS 17+ / iPadOS 17+",url:zhHomeUrl,downloadUrl:"https://apps.apple.com/app/id6846309214",publisher:{"@id":origin+"/#organization"},offers:[{"@type":"Offer",name:"免費方案",price:"0",priceCurrency:"USD",url:"https://apps.apple.com/app/id6846309214"}]},
    {"@type":"FAQPage","@id":zhHomeUrl+"#faq",mainEntity:ZH_FAQ.map(f=>({"@type":"Question",name:f.question,acceptedAnswer:{"@type":"Answer",text:f.answer}}))}
  ]
};
const localizedHome=baseHome.replace('<html lang="en">','<html lang="zh-Hant">')
  .replace(/<title>.*?<\/title>/s,`<title>${escape(zhTitle)}</title>`)
  .replace(/<meta\s+name="description"\s+content="[^"]*"\s*\/>/,`<meta name="description" content="${escape(zhDescription)}" />`)
  .replace(/<link rel="canonical" href="[^"]*"\s*\/>/,`<link rel="canonical" href="${zhHomeUrl}" />`)
  .replace(/<meta property="og:title" content="[^"]*"\s*\/>/,`<meta property="og:title" content="${escape(zhTitle)}" />`)
  .replace(/<meta\s+property="og:description"\s+content="[^"]*"\s*\/>/,`<meta property="og:description" content="${escape(zhDescription)}" />`)
  .replace(/<meta property="og:url" content="[^"]*"\s*\/>/,`<meta property="og:url" content="${zhHomeUrl}" />`)
  .replace(/<meta property="og:image:alt" content="[^"]*"\s*\/>/,`<meta property="og:image:alt" content="Solem 專注計時器與番茄鐘" />`)
  .replace(/<meta name="twitter:title" content="[^"]*"\s*\/>/,`<meta name="twitter:title" content="${escape(zhTitle)}" />`)
  .replace(/<meta\s+name="twitter:description"\s+content="[^"]*"\s*\/>/,`<meta name="twitter:description" content="${escape(zhDescription)}" />`)
  .replace(/<meta name="twitter:image:alt" content="[^"]*"\s*\/>/,`<meta name="twitter:image:alt" content="Solem 專注計時器與番茄鐘" />`)
  .replace(/<script type="application\/ld\+json">[\s\S]*?<\/script>/,`<script type="application/ld+json">${json(zhGraph)}</script>`);
writePage("/",inject(baseHome.replace("</head>",alternateMarkup()+"\n</head>"),render("home","en")));
writePage("/zh-Hant/",inject(localizedHome.replace("</head>",alternateMarkup()+"\n</head>"),render("home","zh-Hant")));
for (const key of ["privacy","support"]) {
  const file=path.join(outDir,key,"index.html");
  fs.writeFileSync(file,inject(fs.readFileSync(file,"utf8"),render(key)),"utf8");
}

const staticDir=path.resolve(websiteRoot,"static");
for (const fileName of ["robots.txt","sitemap.xml","llms.txt","404.html","media/iphone-bezel.webp","media/og-card.png"]) {
  const srcPath=path.join(staticDir,fileName),destPath=path.join(outDir,fileName);
  if (!fs.existsSync(srcPath)) throw new Error(`Missing required static SEO/AEO file: ${srcPath}`);
  fs.mkdirSync(path.dirname(destPath),{recursive:true});fs.copyFileSync(srcPath,destPath);
}

const templatePath=path.join(outDir,"guide-template.html");
const template=fs.readFileSync(templatePath,"utf8");
if(!template.includes("<!--guide-meta-->"))throw new Error("Missing guide meta placeholder");
const sitemapFile=path.join(outDir,"sitemap.xml"),llmsFile=path.join(outDir,"llms.txt");
let sitemap=fs.readFileSync(sitemapFile,"utf8").replace('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">','<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">')
  .replace(`    <loc>${origin}/</loc>\n`,`    <loc>${origin}/</loc>\n${xmlAlternates()}`);
let llms=fs.readFileSync(llmsFile,"utf8");
const addSitemap=(url,date,slug)=>{sitemap=sitemap.replace("</urlset>",`  <url>\n    <loc>${url}</loc>\n${xmlAlternates(slug)}    <lastmod>${date}</lastmod>\n  </url>\n</urlset>`);};
addSitemap(zhHomeUrl,"2026-12-31");
llms+=`\n- [Solem 繁體中文首頁](${zhHomeUrl}): iPhone 與 iPad 番茄鐘、方案、離線聲景與小工具。\n`;
const seen=new Set(),enSlugs=new Set(),zhSlugs=new Set();
for (const guide of [...GUIDES,...ZH_GUIDES]) {
  const locale=guide.locale??"en", route=localizedGuidePath(guide.slug,locale);
  if(!/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(guide.slug)||["privacy","support","assets","media"].includes(guide.slug)||seen.has(route))throw Error("Invalid guide route");
  if(locale==="zh-Hant"&&!isPairedGuide(guide.slug))throw Error("Unpaired translation");
  seen.add(route);(locale==="en"?enSlugs:zhSlugs).add(guide.slug);
  const url=origin+route;
  const graph={"@context":"https://schema.org","@graph":[{"@type":"Article","@id":url+"#article",headline:guide.h1,description:guide.description,url,datePublished:guide.published,dateModified:guide.lastModified,inLanguage:locale,image:origin+"/media/og-card.png",author:{"@type":"Organization",name:"Aspectly Labs",url:origin},publisher:{"@type":"Organization",name:"Aspectly Labs",url:origin},mainEntityOfPage:{"@type":"WebPage","@id":url}},{"@type":"BreadcrumbList",itemListElement:[{"@type":"ListItem",position:1,name:"Solem",item:origin+homePath(locale)},{"@type":"ListItem",position:2,name:guide.h1,item:url}]}]};
  const meta=`${GUIDE_OUTPUT_MARKER}
<title>${escape(guide.title)}</title>
<meta name="description" content="${escape(guide.description)}" />
<link rel="canonical" href="${url}" />
${alternateMarkup(guide.slug)}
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
<script type="application/ld+json">${json(graph)}</script>`;
  writePage(route,inject(template.replace('<html lang="en">',`<html lang="${locale}">`).replace("<!--guide-meta-->",meta),renderGuide(guide)));
  addSitemap(url,guide.lastModified,guide.slug);
  llms+=`\n- [${guide.h1}](${url}): ${guide.description}\n`;
  console.log("Prerendered",route);
}
if([...zhSlugs].some(slug=>!enSlugs.has(slug))||[...enSlugs].some(slug=>isPairedGuide(slug)&&!zhSlugs.has(slug)))throw Error("Locale pair registry drift");
fs.writeFileSync(sitemapFile,sitemap,"utf8");fs.writeFileSync(llmsFile,llms,"utf8");
fs.unlinkSync(templatePath);
pruneGeneratedGuides(outDir,enSlugs);
pruneGeneratedGuides(path.join(outDir,"zh-Hant"),zhSlugs);
