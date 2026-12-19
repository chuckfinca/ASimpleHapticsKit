import Foundation

/// What one haptic event feels like: a short pattern of taps and swells for Core Haptics, and the system feedback to
/// give instead on hardware Core Haptics can't drive. An app designs its own feels; the kit only plays them.
public struct HapticFeel: Hashable, Sendable {
    public var pulses: [HapticPulse]
    public var fallback: SystemFeedback

    public init(pulses: [HapticPulse], fallback: SystemFeedback) {
        self.pulses = pulses
        self.fallback = fallback
    }

    /// One tap. `intensity` and `sharpness` are Core Haptics' 0–1: a sharp tap is a crisp click, a dull one a thud.
    public static func tap(intensity: Float, sharpness: Float, fallback: SystemFeedback) -> HapticFeel {
        HapticFeel(pulses: [.tap(intensity: intensity, sharpness: sharpness)], fallback: fallback)
    }

    /// Two taps `gap` seconds apart, the second at `secondIntensity` (the first's by default).
    public static func doubleTap(intensity: Float, sharpness: Float, gap: TimeInterval, secondIntensity: Float? = nil,
                                 fallback: SystemFeedback) -> HapticFeel {
        HapticFeel(pulses: [.tap(intensity: intensity, sharpness: sharpness),
                            .tap(intensity: secondIntensity ?? intensity, sharpness: sharpness, at: gap)],
                   fallback: fallback)
    }

    /// A buzz that rises and falls away over `duration` seconds, rather than a tap.
    public static func swell(intensity: Float, sharpness: Float, duration: TimeInterval, fallback: SystemFeedback) -> HapticFeel {
        HapticFeel(pulses: [.swell(intensity: intensity, sharpness: sharpness, duration: duration)], fallback: fallback)
    }
}

/// One part of a feel, starting `time` seconds after the feel does.
public struct HapticPulse: Hashable, Sendable {
    public enum Shape: Hashable, Sendable {
        /// Core Haptics' transient event: a single click, as short as the hardware makes it.
        case tap
        /// Core Haptics' continuous event, its strength rising to `intensity` a third of the way in and falling to
        /// nothing at the end.
        case swell(duration: TimeInterval)
    }

    public var shape: Shape
    public var time: TimeInterval
    public var intensity: Float
    public var sharpness: Float

    public static func tap(intensity: Float, sharpness: Float, at time: TimeInterval = 0) -> HapticPulse {
        HapticPulse(shape: .tap, time: time, intensity: intensity, sharpness: sharpness)
    }

    public static func swell(intensity: Float, sharpness: Float, duration: TimeInterval, at time: TimeInterval = 0) -> HapticPulse {
        HapticPulse(shape: .swell(duration: duration), time: time, intensity: intensity, sharpness: sharpness)
    }
}

/// UIKit's feedback generators, named here so the kit's model builds where UIKit doesn't (the Mac's `swift test`).
public enum SystemFeedback: Hashable, Sendable {
    case impact(ImpactStyle, intensity: Double = 1)
    case selection
    case notification(NotificationKind)
    case none

    public enum ImpactStyle: Hashable, Sendable { case light, medium, heavy, soft, rigid }
    public enum NotificationKind: Hashable, Sendable { case success, warning, error }
}
