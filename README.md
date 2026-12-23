# ASimpleHapticsKit

[![Tests](https://github.com/chuckfinca/ASimpleHapticsKit/actions/workflows/tests.yml/badge.svg)](https://github.com/chuckfinca/ASimpleHapticsKit/actions/workflows/tests.yml)

Haptics named in your app's own words. List the events, say what each feels like, and play them.

```swift
import ASimpleHapticsKit

enum AppHaptic { case tick, saved, refused }

let haptics = HapticFeedback<AppHaptic>(feel: { event in
    switch event {
    case .tick: .tap(intensity: 0.4, sharpness: 0.8, fallback: .selection)
    case .saved: .swell(intensity: 0.5, sharpness: 0.2, duration: 0.14, fallback: .impact(.soft))
    case .refused: .doubleTap(intensity: 0.9, sharpness: 0.3, gap: 0.1, fallback: .notification(.warning))
    }
})

haptics.play(.saved)
```

The kit plays them through Core Haptics, uses the fallback on iPhones without it, and does nothing on an iPad or a Mac.
It starts the engine when needed, stops it when idle or in the background, recovers when the system resets it, and
leaves your app's audio session alone.

- **No delay:** call `prepare(for:)` at touch-down and `gestureEnded()` when the touch ends.
- **An on/off switch:** `haptics.isEnabled`, remembered between launches.
- **Tests:** pass `RecordingHapticPlayer`, from `ASimpleHapticsKitTesting`, and check what was `played`.

## Install

Add `https://github.com/chuckfinca/ASimpleHapticsKit` in Xcode, or in `Package.swift`:

```swift
.package(url: "https://github.com/chuckfinca/ASimpleHapticsKit", .upToNextMinor(from: "0.1.1"))
```

Requires iOS 16 and Xcode 26.

[MIT](LICENSE)
