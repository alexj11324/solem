# Solem

Native iOS Pomodoro / focus timer built with SwiftUI and Metal.

## Features

- Tap or hold and drag the timer to set 5–180 minutes or choose ∞ for an open-ended session
- Finish an open-ended session to count it toward the next long break, or give up to discard a session
- Configurable short and long breaks, with separate auto-start options for breaks and focus
- Dusk and all 30 [Paper Shaders gallery entries](https://github.com/paper-design/shaders/blob/main/docs/src/app/home-thumbnails.ts) with native Metal previews (7 image filters, 3 logo animations and 20 effects) under [Apache 2.0](Solem/PaperShaders.txt)
- Lifecycle-correct timer persistence across relaunch and backgrounding
- Branded settings with shader theme tiles, preset-based duration sheets, cycle length, auto-start, sounds, and haptics
- iOS 26 Liquid Glass controls with material fallbacks for earlier iOS versions
- Dynamic Type, VoiceOver labels, Reduce Motion rendering fallback, and pause-aware shader rendering
- Local completion notifications and idle-timer prevention while a session is running

## Build

```bash
brew install xcodegen
xcodegen generate
xcodebuild -project Solem.xcodeproj -scheme Solem -destination 'platform=iOS Simulator,name=iPhone 17' build
```

Open `Solem.xcodeproj` in Xcode to run on a simulator or device.

## CI

GitHub Actions builds the app, fails on deprecated API warnings, and runs `xcodebuild analyze`.
