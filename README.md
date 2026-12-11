# Solem

Native iOS Pomodoro / focus timer built with SwiftUI and Metal.

## Features

- Automatic Focus, Short Break, and Long Break progression without mode-switching clutter on the home screen
- Thirteen animated Metal themes with live previews, including eight native adaptations of [Paper Shaders](https://github.com/paper-design/shaders) under [Apache 2.0](Solem/PaperShaders.txt)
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
