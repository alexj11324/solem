# Native focus guides (#19)

2026-12-31 scope: three new English public website pages, not browser-based timers. Production sitemap before this change contained only home, support and privacy. Main `7c1e771` last changed Dec 23; #14 was a homepage SEO refresh. Open #13 privacy, #17 campaign attribution and #18 accessibility remain separate. No site deploy or App Store change.

## Evidence and search intent

- Offline workflow: [Solem App Store](https://apps.apple.com/us/app/solem-focus-pomodoro-timer/id6846309214), `.agents/product-marketing.md`, `website/static/llms.txt`; [Apple Airplane Mode](https://support.apple.com/en-ie/108785), [Apple Music offline help](https://support.apple.com/en-euro/guide/iphone/iph0cff2d191/ios). The native app supports local timer and built-in sounds, not absolute absence of network activity. Purchases, content refresh, streaming and cloud sync have network requirements.
- Widgets: [actual user asking for task duration and widget](https://www.reddit.com/r/pomodoro/comments/1yvavuj/looking_for_a_pomodoro_app_recommendation/), [Apple widget setup](https://support.apple.com/en-gb/118610), [Lock Screen/Live Activities](https://support.apple.com/guide/iphone/access-features-from-the-lock-screen-iphcd5c65ccf/ios); `SolemWidgets/TimerWidget.swift` defines Solem Timer and supported families; `Solem/ViewModels/TimerSurfaces.swift` checks Activity authorization. Dynamic Island requires compatible iPhone.
- Silent alerts: [actual timer notification question](https://www.reddit.com/r/ios/comments/pwd6e6), [Apple Focus settings](https://support.apple.com/en-mt/guide/iphone/iph21d43af5b/ios), `Solem/Views/SettingsView.swift` shows gated System Alarm and requests authorization. Free completion chimes and local notifications differ from Pro iOS 26+ System Alarm. No alarm guarantee for all device conditions.

These sources demonstrate task intent, not monthly search volume, rankings or traffic. Product copy uses verified marketing context rather than claims about an unpublished accessibility label or an arbitrary competitor. First-party app and settings references are distinct from Apple's OS documentation.

## Build and verification

`website/src/data/guides.ts` is the finite editorial source. Existing React SiteHeader/SiteFooter, button and design tokens are reused. Vite builds one shared guide input; prerender writes only explicit slug directories in the established `Content/Site` tree and removes the intermediate HTML template. Build uses existing static sitemap and llms sources and appends guide records; there are no unsupported hreflang alternates. The homepage guide section gives direct crawlable links; each guide points to the others and the App Store. No new dependency, network API, app setting or public posting code.

From website/: `pnpm install --frozen-lockfile`, `pnpm exec tsc --noEmit`, `pnpm build`, `pnpm test:guides`. Inspect compiled static SSR HTML, actual 390px and 1440px browser screenshots, local GET/HEAD and unknown path behavior, and confirm clean repeat build. Independent reviewer must inspect the exact commit and real artifacts before push/PR. Existing protected iOS CI applies; no direct production deploy.
