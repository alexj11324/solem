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
- Small and medium Home Screen widgets with one-session shortcuts, plus inline and rectangular Lock Screen widgets
- Live Activities on the Lock Screen and Dynamic Island for countdowns, unlimited focus and breaks
- Local completion notifications and idle-timer prevention while a session is running

## Build

```bash
brew install xcodegen
xcodegen generate
xcodebuild -project Solem.xcodeproj -scheme Solem -destination 'platform=iOS Simulator,name=iPhone 17' build
```

Open `Solem.xcodeproj` in Xcode to run on a simulator or device. For physical devices, sign Solem and SolemWidgets with the same team and enable the `group.com.alexj11324.solem` App Group on both identifiers.

Launch Solem once, then add Solem Timer from the widget gallery. Tap a preset on the medium widget to start a session without changing your saved focus duration. When iOS suspends Solem, the system clock runs to the deadline. Reopening Solem advances the session and refreshes its Live Activity.

## CI

GitHub Actions builds the app, fails on deprecated API warnings, and runs `xcodebuild analyze`.
