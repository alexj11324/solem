---
name: solem-appstore-copy
description: Solem-specific orchestrator for App Store release notes (What's New), metadata, and screenshot copy. Enforces Solem's product truth, Pro/Free tiering, banned engineering items, and invokes the installed copywriting/ASO/anti-slop skills.
---

# Solem App Store Copy Orchestrator

Before writing or editing ANY Solem App Store `whatsNew`, metadata, or screenshot copy:
1. Read `.agents/product-marketing.md` (single source of truth for features, Free vs Pro tiering, and banned terms).
2. Read and apply the installed skills for your task:
   - **Screenshots:** `aso` + `app-store-screenshots` + `ogilvy` + `copy-editing` + `stop-slop`
   - **Release Notes:** `app-store-changelog` + `copy-editing` + `stop-slop`
   - **Metadata:** `aso` + `copywriting` + `ogilvy` + `copy-editing` + `stop-slop`

## 1. Release Notes ("What's New") 3-Tier Filter

Never dump `git log` commit-by-commit. Classify every change since the last released App Store version:
- **Tier 1 (MUST include — User Hero Value):** System Alarm for Silent & Focus mode (Solem Pro), completion chimes, daily focus reminders, new themes, new soundscapes, widgets/Live Activities, stats.
- **Tier 2 (Optional — Max 1 concise bullet):** Visible UX upgrades (e.g., Home Screen widget setup guide, cleaner Apple Music connection button).
- **Tier 3 (STRICTLY BANNED — Never mention):** Push opt-in/update invite sheets, notification badges/symbols, App Store review prompts, promo/special-offer systems, paywall tweaks, AdServices/attribution SDKs, `PrivacyInfo.xcprivacy`, icon swaps, refactors.

### Hard Rules
- Put the #1 user benefit in the first 170 characters.
- Zero raw API/framework jargon (`AlarmKit`, `Metal`, `GPU`, `SwiftUI`, `APNs`).
- Zero AI slop (`stop-slop` score must be >= 35/50; zero em-dashes, zero adverbs, zero clichés).
- Accurately label Solem Pro features (e.g., System Alarm).

## 2. Screenshot Copy & Ordering Rules
- **Slots 1–5 (Core Differentiators First):** 1. Focus & Pomodoro hero outcome, 2. 14 living ambient themes, 3. 15 offline soundscapes & Apple Music, 4. System Alarm ringing through Silent & Focus mode (Solem Pro — MUST use real full-screen AlarmKit capture), 5. Flexible 5–180 min countdown & `∞` count-up + Auto-Repeat.
- **Slots 6–8 (Mass-Market Breadth Last):** 6. Focus stats & peak hours, 7. 3D awards & daily streaks, 8. Complete iPhone & iPad essentials grid (widgets, iCloud Sync, Apple Health, daily reminders, chimes, no account, no ads).
- **One idea per headline**, 3–5 words per line, parsed in <1 second at search thumbnail size.
- **100% real screenshots only** — zero fabricated lock screens, zero pasted stickers, zero Settings lists.

## 3. Mandatory Gates
1. **Blind Adversarial Review:** Before presenting to the user, pass all copy + rendered images through an independent blind subagent running `.agents/skills/adversarial-review/SKILL.md`.
2. **App Store Connect Diff Gate:** Before submitting any build, verify `asc localizations list` across every locale confirms `whatsNew` is fresh (not carried over from the prior version) and passes every rule above.
