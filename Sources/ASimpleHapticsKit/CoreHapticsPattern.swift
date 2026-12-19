@preconcurrency import CoreHaptics

/// A feel as Core Haptics' events and curves. Kept apart from the player so it can be tested on a Mac, which has
/// Core Haptics' types but no hardware.
enum CoreHapticsPattern {
    static func pattern(for feel: HapticFeel) throws -> CHHapticPattern {
        try CHHapticPattern(events: feel.pulses.map(event), parameterCurves: feel.pulses.compactMap(swellCurve))
    }

    static func event(for pulse: HapticPulse) -> CHHapticEvent {
        let parameters = [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: pulse.intensity),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: pulse.sharpness),
        ]
        switch pulse.shape {
        case .tap:
            return CHHapticEvent(eventType: .hapticTransient, parameters: parameters, relativeTime: pulse.time)
        case .swell(let duration):
            return CHHapticEvent(eventType: .hapticContinuous, parameters: parameters, relativeTime: pulse.time, duration: duration)
        }
    }

    /// The rise and fall of a swell: the curve scales the event's intensity, from nothing to all of it a third of
    /// the way in, and back to nothing at the end.
    static func swellCurve(for pulse: HapticPulse) -> CHHapticParameterCurve? {
        guard case .swell(let duration) = pulse.shape else { return nil }
        let points = [
            CHHapticParameterCurve.ControlPoint(relativeTime: 0, value: 0),
            CHHapticParameterCurve.ControlPoint(relativeTime: duration / 3, value: 1),
            CHHapticParameterCurve.ControlPoint(relativeTime: duration, value: 0),
        ]
        return CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: points, relativeTime: pulse.time)
    }
}
