# ASimpleHapticsKit

Haptics an app names in its own words. The app lists its events (`saved`, `limitReached`) and what each
feels like; the kit plays them through Core Haptics, falls back to UIKit's feedback generators where Core
Haptics can't drive the hardware, and does nothing, cheaply, on an iPad or a Mac. Written for a
piano practice app, for any app to skin with its own feels.

- **`HapticFeedback<Event>`**: `play(_:)`, `prepare(for:)` at touch-down, `gestureEnded()`, and an on/off
  switch kept in user defaults (`isEnabled`, on until turned off).
- **`HapticFeel`**: a pattern of `HapticPulse`s (taps and swells, each with Core Haptics' intensity and
  sharpness, 0–1, at a time from the start) and a `SystemFeedback` fallback. `.tap`, `.doubleTap`, `.swell`.
- **Players** (`HapticPlaying`): `CoreHapticsPlayer`, `SystemFeedbackPlayer`, `SilentHapticPlayer`;
  `HapticPlayers.forThisDevice()` picks one. **`RecordingHapticPlayer`** (`ASimpleHapticsKitTesting`) stands in
  for the hardware in tests.

## Requirements

- iOS 16.0+ (macOS 13+ builds it, silent, so `swift test` runs on a Mac)
- Swift 6 (swift-tools 6.0; the package builds in the Swift 6 language mode)

## Installation

In Xcode: File → Add Package Dependencies, then `https://github.com/chuckfinca/ASimpleHapticsKit`. In a `Package.swift`:

```swift
dependencies: [
    // Before 1.0, a minor version may change the API.
    .package(url: "https://github.com/chuckfinca/ASimpleHapticsKit", .upToNextMinor(from: "0.1.0"))
]
```

## Quick start

```swift
import ASimpleHapticsKit

enum AppHaptic { case tick, saved, refused }

@MainActor
enum Haptics {
    static let feedback = HapticFeedback<AppHaptic>(feel: { event in
        switch event {
        case .tick: .tap(intensity: 0.4, sharpness: 0.8, fallback: .selection)
        case .saved: .swell(intensity: 0.5, sharpness: 0.2, duration: 0.14, fallback: .impact(.soft))
        case .refused: .doubleTap(intensity: 0.9, sharpness: 0.3, gap: 0.1, fallback: .notification(.warning))
        }
    })
    static func play(_ event: AppHaptic) { feedback.play(event) }
}
```

Call `prepare(for:)` when a touch begins that will probably end in a haptic (a button's touch-down, a
gesture's `.began`) and `gestureEnded()` when it ends. Apple's advice is that preparing helps only shortly
before the haptic; preparing at the moment of playing does nothing useful.

Show the switch with `@AppStorage("haptics") var haptics = true` (or `HapticSetting().key`).

## How the Core Haptics engine is run

- Started lazily, at the first `prepare` or `play`, and kept started from `prepare` to `gestureEnded`, so the
  taps of a drag or a held button aren't held up by starting it.
- Stopped 10 s (`idleStopDelay`) after its last use outside a gesture, and at once when the app goes to the
  background; started again by the next play.
- `playsHapticsOnly`: it neither needs nor changes the app's audio session, so an app's `AVAudioEngine` is left
  alone.
- `stoppedHandler`: marked stopped, started again at the next play. `resetHandler`: every pattern player is
  made again, as Apple requires after the haptic server resets.
- One pattern player per feel, made once and reused.

Everything runs on the main actor, in answer to a touch. Never call it from an audio render thread.

## The system's haptics setting

UIKit's feedback generators follow Settings → Sounds & Haptics → System Haptics. There is no public API to read
that setting, and Apple's documentation doesn't say whether Core Haptics follows it; an app should offer its
own switch (`isEnabled`).
