import ASimpleHapticsKit

/// Stands in for the hardware in tests: it keeps what it was asked to do, in order.
/// For an app's tests as well as the kit's.
@MainActor
public final class RecordingHapticPlayer: HapticPlaying {
    public enum Call: Equatable, Sendable {
        case prepare(HapticFeel)
        case play(HapticFeel)
        case gestureEnded
        case stop
    }

    public private(set) var calls: [Call] = []

    public init() {}

    public var played: [HapticFeel] {
        calls.compactMap { if case .play(let feel) = $0 { feel } else { nil } }
    }

    public func reset() { calls.removeAll() }

    public func prepare(for feel: HapticFeel) { calls.append(.prepare(feel)) }
    public func play(_ feel: HapticFeel) { calls.append(.play(feel)) }
    public func gestureEnded() { calls.append(.gestureEnded) }
    public func stop() { calls.append(.stop) }
}
