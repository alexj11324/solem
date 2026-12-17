# Solem

Native iOS focus timer built with SwiftUI and Metal.

## Features

- Tap or hold and drag the timer to set 5–180 minutes or choose ∞ for an open-ended session
- Finish an open-ended session to count it toward the next long break, or give up to discard a session
- By default, a completed focus session stops at the result screen. Choose Done or take a short or long break.
- Auto-repeat alternates timed focus and breaks until stopped.
- Dusk and all 30 [Paper Shaders gallery entries](https://github.com/paper-design/shaders/blob/main/docs/src/app/home-thumbnails.ts) with native Metal previews (7 image filters, 3 logo animations and 20 effects) under [Apache 2.0](Solem/PaperShaders.txt)
- Lifecycle-correct timer persistence across relaunch and backgrounding
- Branded settings with shader theme tiles, preset-based duration sheets, break timing, auto-repeat, sounds, and haptics
- iOS 26 Liquid Glass controls with material fallbacks for earlier iOS versions
- Dynamic Type, VoiceOver labels, Reduce Motion rendering fallback, and pause-aware shader rendering
- Small and medium Home Screen widgets with one-session shortcuts, plus inline and rectangular Lock Screen widgets
- Live Activities on the Lock Screen and Dynamic Island for countdowns, unlimited focus and breaks
- Local completion notifications and optional idle-timer prevention during foreground focus

## Tags and focus time

Choose Work, Study or Reading to tag a session. Open **Settings → Stats → Week** to compare focus time by tag with the previous week. Use the arrows to browse earlier weeks or tap a day to see its totals and sessions. In **Focus history**, tap a session to change its tag.

Weekly comparisons are free. Solem Pro adds custom tags and **Peak focus hours**, which shows the busiest hour of the displayed week across all tags or for one tag. If Pro expires, your tags and history stay on your device.

## Auto-repeat

Enable **Settings → Timer → Auto-repeat** whenever you want. Your choice stays saved when you select ∞; it takes effect the next time you start a timed focus session. Each completed focus counts once. A short or long break starts automatically, followed by another focus. Skip a break to start the next focus immediately. Turn off Auto-repeat to stop after the current phase. Open-ended sessions finish manually.

## Sync

When iCloud Drive is available, Solem syncs completed sessions, tags and preferences. Session numbers follow start times. The active timer stays on its original device. Configure the main app for iCloud Documents with iCloud.com.alexjiang.Solem and HealthKit. The widget uses only the App Group.

For mindfulness practice, turn on **Settings → Sync → Apple Health** and grant write access to Mindful Minutes. Only new local focus time after authorization is saved. Pauses and breaks are excluded.

## Build

```bash
brew install xcodegen
xcodegen generate
xcodebuild -project Solem.xcodeproj -scheme Solem -destination 'platform=iOS Simulator,name=iPhone 17' build
```

Open `Solem.xcodeproj` in Xcode to run on a simulator or device. For physical devices, sign Solem and SolemWidgets with the same team and enable the `group.com.alexj11324.solem` App Group on both identifiers.

Launch Solem once, then add Solem Timer from the widget gallery. Tap a preset on the medium widget to start a session without changing your saved focus duration. When iOS suspends Solem, the system clock runs to the deadline. Reopening Solem advances the session and refreshes its Live Activity.

## Solem Pro

Solem uses RevenueCat's current offering and the `pro` entitlement. Set `REVENUECAT_APPLE_KEY` to the public iOS SDK key for `com.alexjiang.Solem` in an untracked `Purchases.local.xcconfig` in the repository root, or pass the build setting through Xcode.

Both configurations use Apple's product catalog by default. Use a development-signed build on a device for Apple sandbox testing. Only Debug accepts an explicit `REVENUECAT_PUBLIC_KEY` build override for RevenueCat Test Store.

The Pro entry is hidden if the selected configuration has a missing or mismatched public key. Use Settings → Pro to test purchasing and restoring. Only the main app links RevenueCat.

The comparison uses [the theme and feature catalog](Content/README.md). Before purchase, swipe through up to three theme previews. Annual, monthly, and lifetime plans unlock the same Pro features. The trial timeline appears inline when the eligible annual plan is selected. With notification permission, Solem schedules one local reminder 48 hours before a confirmed renewing trial expires. Reopening Solem refreshes the subscription state and replaces or cancels the pending reminder as needed. Active members open **Settings → Solem Pro** to see their benefits and renewal, expiry or lifetime status.

## Theme and award catalog

The app checks [the live catalog](https://solem-content.pages.dev/v1/catalog.json) on foreground entry.
It downloads new images by SHA-256 and publishes the manifest to the widget App Group only after every
referenced asset passes validation. A failed refresh keeps the last complete version. The bundled
collection covers a first launch without a connection.

Edit `Content/catalog.json` to reorder themes, change artwork or add presets. Choose an existing
`SolemThemeEngine` and a unique ID. Use the `texture` field only on image filters. Keep IDs stable
so saved settings and history still resolve. Awards support sessions, hours, streaks and dates.
A date target counts civil days from 1970-01-01 using the local date when the session ended.
Keep published award IDs, rules and targets in the catalog. An unearned date award disappears
after its day, while an earned award stays in the collection.

On macOS, run `Content/publish.sh` to build a temporary package, compare the active award rules
and validate the files with the app's Swift parser and ImageIO. With authenticated Wrangler on
PATH, `Content/publish.sh --publish` also uploads the static assets to the `solem-content` Pages
project and verifies the live manifest. Set `WRANGLER` to an absolute executable path if needed.
New rendering engines or new rule types require an app build.

## CI

GitHub Actions builds the app, fails on deprecated API warnings, and runs `xcodebuild analyze`.
