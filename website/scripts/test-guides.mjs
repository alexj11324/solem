import assert from "node:assert/strict";
import { test } from "node:test";
import fs from "node:fs";
import path from "node:path";
import os from "node:os";
import { GUIDE_OUTPUT_MARKER, pruneGeneratedGuides } from "./guide-output.mjs";
import { fileURLToPath } from "node:url";
import { GUIDES, ZH_GUIDES, findGuide, guidePath } from "../src/data/guides.ts";

const site = fileURLToPath(new URL("../../Content/Site/", import.meta.url));
const origin = "https://getsolem.com";
const read = name => fs.readFileSync(path.join(site, name), "utf8");
const home = read("index.html"), sitemap = read("sitemap.xml"), llms = read("llms.txt");
const escape = text => text.replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;").replaceAll('"', "&quot;").replaceAll("'", "&#39;");
const count = (str, term) => str.split(term).length - 1;

test("every finite guide has unique metadata, server-rendered text and discoverable navigation", () => {
  assert.equal(GUIDES.length,4);
  for (const key of ["slug","title","h1","description"]) assert.equal(new Set(GUIDES.map(g=>g[key])).size,GUIDES.length);
  for (const guide of GUIDES) {
    const href = guidePath(guide.slug), url = origin+href, html=read(`${guide.slug}/index.html`);
    assert.equal(findGuide(href),guide);
    assert.equal(count(html, `<link rel="canonical" href="${url}" />`),1);
    assert.equal(count(html,"<h1 "),1);
    assert.ok(html.includes(escape(guide.title)));
    assert.ok(html.includes(escape(guide.description)));
    assert.ok(html.includes(guide.h1));
    assert.ok(html.includes(guide.lead));
    for (const section of guide.sections) assert.ok(html.includes(escape(section.heading)));
    for (const ref of guide.references) assert.ok(html.includes(`href="${escape(ref.url)}"`));
    assert.ok(html.includes("https://apps.apple.com/app/id6846309214?ct=website&amp;mt=8"));
    assert.ok(home.includes(`href="${href}"`));
    assert.equal(count(sitemap,`<loc>${url}</loc>`),1);
    assert.equal(count(llms,`(${url})`),1);
    assert.doesNotMatch(html,/<!--(?:app-html|guide-meta)-->/);
    assert.equal(count(html,'rel="alternate"'),3);
    const ld=JSON.parse(html.match(/<script type="application\/ld\+json">(.*?)<\/script>/s)[1]);
    const [article,breadcrumb]=ld["@graph"];
    assert.equal(article["@type"],"Article");
    assert.equal(article.url,url); assert.equal(article.headline,guide.h1);
    assert.equal(article.description,guide.description);
    assert.equal(article.datePublished,guide.published);
    assert.equal(article.dateModified,guide.lastModified);
    assert.ok(html.includes(GUIDE_OUTPUT_MARKER));
    assert.equal(breadcrumb.itemListElement[1].item,url);
    assert.equal(breadcrumb.itemListElement[1].name,guide.h1);
    for(const other of GUIDES.filter(g=>g.slug!==guide.slug)) assert.ok(html.includes(`href="${guidePath(other.slug)}"`));
    for (const asset of html.matchAll(/(?:src|href)="(\/assets\/[^"?#]+|\/media\/[^"?#]+)"/g)) assert.ok(fs.existsSync(path.join(site,asset[1])),asset[1]);
  }
});

test("unknown routes have no generated page; legacy static SEO and product routes are preserved",()=>{
  assert.equal(findGuide("/unregistered-guide/"),undefined);
  assert.equal(fs.existsSync(path.join(site,"guide-template.html")),false);
  assert.equal(fs.existsSync(path.join(site,"unregistered-guide/index.html")),false);
  assert.match(read("404.html"),/noindex/);
  assert.match(read("robots.txt"),/Sitemap: https:\/\/getsolem.com\/sitemap.xml/);
  for(const [name,url] of [["index.html",`${origin}/`],["support/index.html",`${origin}/support/`],["privacy/index.html",`${origin}/privacy/`]]) {
    assert.ok(read(name).includes(`href="${url}"`));
    assert.equal(count(sitemap,`<loc>${url}</loc>`),1);
  }
  assert.equal(count(sitemap,"<loc>"),12);
  assert.match(sitemap,/<loc>https:\/\/getsolem.com\/support\/<\/loc>\s*<lastmod>2026-12-22<\/lastmod>/);
  assert.match(read("pomodoro-timer-silent-mode/index.html"),/Solem Pro on iOS 26 or later/);
  assert.match(read("offline-pomodoro-timer/index.html"),/A running timer stays on the device/);
  assert.match(read("offline-pomodoro-timer/index.html"),/Choose the Work, Study, or Reading tag if desired, then tap Play\./);
  assert.match(read("pomodoro-timer-widgets/index.html"),/compatible iPhone models/);
});


test("removed or renamed guides stop existing without pruning unrelated routes",()=>{
  const temp = fs.mkdtempSync(path.join(os.tmpdir(), "solem-guide-prune-"));
  try {
    const put = (slug, body) => { fs.mkdirSync(path.join(temp,slug)); fs.writeFileSync(path.join(temp,slug,"index.html"),body); };
    put("obsolete-guide", GUIDE_OUTPUT_MARKER); put("retained-guide", GUIDE_OUTPUT_MARKER);
    put("support", "real support"); put("privacy", "real privacy");
    put("other-guide", GUIDE_OUTPUT_MARKER); fs.writeFileSync(path.join(temp,"other-guide","unrelated.txt"),"keep");
    pruneGeneratedGuides(temp,new Set(["retained-guide"]));
    assert.equal(fs.existsSync(path.join(temp,"obsolete-guide/index.html")),false);
    assert.equal(fs.existsSync(path.join(temp,"obsolete-guide")),false);
    assert.equal(fs.readFileSync(path.join(temp,"retained-guide/index.html"),"utf8"),GUIDE_OUTPUT_MARKER);
    assert.equal(fs.readFileSync(path.join(temp,"support/index.html"),"utf8"),"real support");
    assert.equal(fs.readFileSync(path.join(temp,"privacy/index.html"),"utf8"),"real privacy");
    assert.equal(fs.existsSync(path.join(temp,"other-guide/index.html")),false);
    assert.equal(fs.readFileSync(path.join(temp,"other-guide/unrelated.txt"),"utf8"),"keep");
  } finally { fs.rmSync(temp,{recursive:true,force:true}); }
});

test("Traditional Chinese is a finite real paired locale, not an English or legal fallback",()=>{
  const zhHome=read("zh-Hant/index.html");
  assert.match(zhHome,/<html lang="zh-Hant">/);
  assert.match(zhHome,/Solem，極簡番茄鐘與專注計時器/);
  assert.match(zhHome,/美國 App Store 美元參考價格/);
  assert.match(zhHome,/US\$17\.99/);
  assert.match(zhHome,/<meta name="description" content="免費在 iPhone/);
  assert.match(zhHome,/<meta property="og:url" content="https:\/\/getsolem.com\/zh-Hant\//);
  assert.match(zhHome,/<meta name="twitter:title" content="Solem｜/);
  assert.equal(count(sitemap,'<xhtml:link rel="alternate"'),30);
  assert.match(zhHome,/支援（英文）/);
  assert.match(zhHome,/隱私權（英文）/);
  assert.match(zhHome,/hrefLang="en" lang="en"/i);
  assert.doesNotMatch(zhHome,/Make time for focus|Generous free tier/);
  for(const [enPath,zhPath] of [["/","/zh-Hant/"],...ZH_GUIDES.map(g=>[guidePath(g.slug),guidePath(g.slug,"zh-Hant")])]){
    const en=read(enPath.slice(1)+"index.html"),zh=read(zhPath.slice(1)+"index.html");
    for(const html of [en,zh]){
      assert.equal(count(html, 'rel="alternate"'),3);
      assert.ok(html.includes(`hreflang="en" href="${origin+enPath}"`));
      assert.ok(html.includes(`hreflang="zh-Hant" href="${origin+zhPath}"`));
      assert.ok(html.includes(`hreflang="x-default" href="${origin+enPath}"`));
    }
    assert.ok(zh.includes(`rel="canonical" href="${origin+zhPath}"`));
    assert.ok(zh.includes('"inLanguage":"zh-Hant"'));
    assert.equal(count(sitemap,`<loc>${origin+zhPath}</loc>`),1);
    assert.equal(count(llms,`(${origin+zhPath})`),1);
  }
  for(const g of ZH_GUIDES){
    const href=guidePath(g.slug,"zh-Hant"),html=read(href.slice(1)+"index.html");
    assert.equal(findGuide(href),g);
    assert.ok(zhHome.includes(`href="${href}"`));
    assert.ok(html.includes(g.h1));
    for(const section of g.sections){assert.ok(html.includes(escape(section.heading)));for(const paragraph of section.paragraphs)assert.ok(html.includes(escape(paragraph)));}
    assert.ok(html.includes(`href="${guidePath(g.slug)}"`));
  }
  for(const missing of ["zh-Hant/support/index.html","zh-Hant/privacy/index.html","zh-Hans/index.html","zh-Hant/unknown/index.html"]){
    assert.equal(fs.existsSync(path.join(site,missing)),false,missing);
  }
  assert.equal(findGuide("/zh-hant/offline-pomodoro-timer/"),undefined);
  assert.ok(fs.readdirSync(site).includes("zh-Hant"));
  for(const unpaired of ["support/index.html","privacy/index.html"]){
    assert.doesNotMatch(read(unpaired),/rel="alternate"/);
    assert.ok(read(unpaired).includes('href="/zh-Hant/"'));
  }
});

test("the new Traditional Chinese silent guide distinguishes ordinary alerts from authorized Pro alarms",()=>{
  const route="/zh-Hant/pomodoro-timer-silent-mode/",html=read(route.slice(1)+"index.html");
  const guide=findGuide(route);
  assert.ok(guide);
  assert.equal(ZH_GUIDES.length,4);
  assert.match(html,/免費完成提示音和本機通知會受到裝置設定影響/);
  assert.match(html,/不代表靜音時一定會響/);
  assert.match(html,/iOS 26 或更新版本的 Solem Pro/);
  assert.match(html,/須先啟用並授權/);
  assert.match(html,/不包含在免費版/);
  assert.match(html,/尚未授權系統鬧鐘/);
  assert.match(html,/手機關機等情況無法保證收到提醒/);
  const [article,breadcrumb]=JSON.parse(html.match(/<script type="application\/ld\+json">(.*?)<\/script>/s)[1])["@graph"];
  assert.equal(article.headline,guide.h1);
  assert.equal(article.description,guide.description);
  assert.equal(article.datePublished,"2027-01-01");
  assert.equal(article.dateModified,"2027-01-01");
  assert.equal(breadcrumb.itemListElement[0].item,origin+"/zh-Hant/");
  assert.equal(breadcrumb.itemListElement[1].item,origin+route);
  assert.ok(html.includes('href="/zh-Hant/#pricing"'));
  assert.ok(html.includes('href="/support/#timer-notifications" hrefLang="en"'));
  for(const ref of guide.references)assert.ok(html.includes(`href="${escape(ref.url)}"`));
  for(const other of ZH_GUIDES.filter(g=>g.slug!==guide.slug)) {
    assert.ok(html.includes(`href="${guidePath(other.slug,"zh-Hant")}"`));
    assert.ok(read(guidePath(other.slug,"zh-Hant").slice(1)+"index.html").includes(`href="${route}"`));
  }
  assert.ok(html.includes("https://apps.apple.com/app/id6846309214?ct=website&amp;mt=8"));
});

test("25/5 and 50/10 use real timed settings and distinguish the free manual flow from Pro repeat", () => {
  const en = read("pomodoro-timer-25-5-vs-50-10/index.html");
  const zh = read("zh-Hant/pomodoro-timer-25-5-vs-50-10/index.html");
  assert.match(en, /100 minutes of focus and 20 minutes of breaks/);
  assert.match(en, /exclude any longer break/);
  assert.match(en, /With the free app, start the suggested break/);
  assert.match(en, /Solem Pro includes Auto-Repeat for timed focus sessions/);
  assert.match(en, /Auto-Repeat does not run in this mode/);
  assert.match(zh, /免費版完成專注後可手動開始建議的休息/);
  assert.match(zh, /Solem Pro 支援倒數專注的「自動循環」/);
  assert.match(zh, /這個模式不會執行自動循環/);
});
