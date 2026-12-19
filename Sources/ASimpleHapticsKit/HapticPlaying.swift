/// What sends a feel to the hardware: Core Haptics, UIKit's feedback generators, or nothing.
/// Always on the main actor, in answer to a touch: never from an audio render thread.
@MainActor
public protocol HapticPlaying: AnyObject {
    /// A touch began that will probably end in `feel`: get ready, so it isn't late, and stay ready until
    /// `gestureEnded`. Apple's advice is to do this at touch-down or when a gesture begins, not when it fires.
    func prepare(for feel: HapticFeel)
    func play(_ feel: HapticFeel)
    /// The touch that `prepare` was for has ended; the player may let the hardware rest once idle.
    func gestureEnded()
    /// Let go of the hardware now (haptics turned off, the app in the background). The next play starts it again.
    func stop()
}

/// For hardware with no haptics, iPads and the Mac: every call returns at once.
@MainActor
public final class SilentHapticPlayer: HapticPlaying {
    public init() {}
    public func prepare(for feel: HapticFeel) {}
    public func play(_ feel: HapticFeel) {}
    public func gestureEnded() {}
    public func stop() {}
}
