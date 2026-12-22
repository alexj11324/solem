# AGENTS.md

## 1. Execution & Bias for Action
- **Execute directly, do not ask unnecessary confirmation questions**: When the user asks for something or points out an issue/reminder, act on it immediately without asking "why" or "should I do this?". If you identify an obviously necessary follow-up step (such as bumping a version, adding a required compliance toggle, or deploying a fix), execute it directly and report the completed result concisely afterward.

## 2. Installed Project Skills & Mandatory Workflow Routing

All project marketing, copywriting, ASO, screenshot, changelog, SEO/AEO, and review skills live in `.agents/skills/`. Before drafting, editing, or reviewing any user-facing copy, web page, or App Store asset, read `.agents/product-marketing.md` first, then load the required skills below:

| Task | Mandatory Skills to Read & Apply (in order) |
| :--- | :--- |
| **App Store Release Notes ("What's New")** | `.agents/product-marketing.md` → `solem-appstore-copy` → `app-store-changelog` → `copy-editing` → `stop-slop` |
| **App Store Screenshots (Design & Copy)** | `.agents/product-marketing.md` → `solem-appstore-copy` → `aso` → `app-store-screenshots` → `ogilvy` → `copy-editing` → `stop-slop` |
| **App Store Metadata (Title / Subtitle / Keywords / Promo / Description)** | `.agents/product-marketing.md` → `aso` → `copywriting` → `ogilvy` → `copy-editing` → `stop-slop` |
| **Website Copy, Landing Page, SEO & AEO** | `.agents/product-marketing.md` → `copywriting` → `copy-editing` → `stop-slop` → `seo-audit` → `seo-technical` → `seo-schema` → `seo-geo` → `ai-seo` |
| **Paywall / Upgrade Flows** | `.agents/product-marketing.md` → `paywalls` → `copywriting` → `stop-slop` |
| **Final Pre-Delivery Quality Gate** | `adversarial-review` (via independent blind review subagent) |

## 3. Mandatory Copywriting & Anti-Slop Rules
- **User benefit first, zero engineering jargon**: Never expose developer framework or API names (`AlarmKit`, `Metal`, `GPU`, `SwiftUI`, `APNs`, `AdServices`, `PrivacyInfo`) in App Store headlines, subheads, pills, or release notes. Translate every capability into plain human outcomes (e.g., "System alarm that rings even in Silent and Focus mode").
- **Zero AI slop (`stop-slop` + `copy-editing`)**:
  - Ban em-dashes (`—`), adverbs (`really`, `just`, `simply`, `seamlessly`, `effortlessly`), AI clichés (`crafted`, `zero clutter`, `elevate`, `stay out of your way`, `一应俱全，毫无打扰`), dramatic fragments (`A. B. C.`), and `Not X, it's Y` contrasts.
  - Every screenshot headline must carry **one concrete idea** (3–5 short words per line, parsed in under 1 second at thumbnail size).
- **Strict Free vs Pro accuracy**: Always match `.agents/product-marketing.md` and `Shared/ContentCatalog.swift`. System Alarm is a **Solem Pro** feature; never imply Pro features are free.
- **Strictly banned from user-facing release notes (`whatsNew`)**: Internal engineering work, growth/monetization plumbing, and trivial UI tweaks MUST NOT appear — explicitly banned: push notification opt-in/invite sheets, notification badges/symbols, App Store rating/review prompts, promo/special-offer infrastructure, AdServices/attribution SDKs, `PrivacyInfo.xcprivacy`, icon swaps, or refactors.

## 4. Visual Asset, Screenshot & UI Integrity Rules
- **100% real screenshots only**: Never fabricate synthetic iOS UI cards, fake Lock Screens, or pasted Dynamic Island stickers inside App Store screenshots, and never put boring Settings menus into marketing hero slides. Always capture genuine iOS Simulator/device screenshots matching the target feature (including real locked full-screen AlarmKit ringing screens) and match in-phone OS language cleanly (no mixed-language UI).
- **Official hardware frames**: On `getsolem.com`, always use Apple's official Design Resources iPhone bezel (`website/static/media/iphone-bezel.webp`), never hand-coded CSS box-shadow phone borders. For App Store galleries, render device frames cleanly via `shots.so`.
- **No cramped buttons or layout collisions**: Audit trailing controls in SwiftUI rows (e.g., `Connect` / `连接` instead of repeating the row title like `Connect Apple Music`) so buttons stay single-line and never squeeze adjacent copy.

## 5. Mandatory Blind Adversarial Review Gate (Before Showing User)
- Before presenting any finished set of App Store screenshots, major copy overhaul, website visual/copy update, or release notes to the user:
  1. Launch an **independent blind review subagent** (fresh context, loaded with `.agents/skills/adversarial-review/SKILL.md`, `.agents/product-marketing.md`, `stop-slop`, `copy-editing`, and `app-store-screenshots` / `aso`).
  2. The reviewer must inspect the **actual rendered images, live HTML, and final copy** — assuming defects exist until proven otherwise.
  3. **If the blind review returns `FAIL` on any item, fix every defect and re-run blind review until it returns `VERDICT: PASS`. Never hand unreviewed or failed deliverables to the user.**

## 6. App Store Release Rules
- **Automatic release after App Review is required for every Solem App Store version.** In App Store Connect, select “Automatically release this version” (`AFTER_APPROVAL`) and verify the saved setting before submitting for review. Do not choose manual release or a scheduled release date. This requirement does not bypass review or pre-submission checks.
- **Pre-submission `whatsNew` diff gate:** Before submitting any new version, run `asc localizations list --version <VERSION_ID> --output json` and verify `whatsNew` was freshly updated across all locales for that version (never accidentally carried over from the previous release) and passes the banned-item + `stop-slop` check.
