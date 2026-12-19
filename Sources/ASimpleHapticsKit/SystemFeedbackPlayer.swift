#if canImport(UIKit)
import UIKit

/// Plays each feel's `fallback` through UIKit's feedback generators, for an iPhone whose hardware Core Haptics can't
/// drive. Unlike Core Haptics, these follow Settings → Sounds & Haptics → System Haptics.
@MainActor
public final class SystemFeedbackPlayer: HapticPlaying {
    private var impactGenerators: [SystemFeedback.ImpactStyle: UIImpactFeedbackGenerator] = [:]
    private lazy var selectionGenerator = UISelectionFeedbackGenerator()
    private lazy var notificationGenerator = UINotificationFeedbackGenerator()

    public init() {}

    /// A generator stays ready for only a few seconds after `prepare`, by UIKit's design, so there's nothing to hold.
    public func prepare(for feel: HapticFeel) {
        switch feel.fallback {
        case .impact(let style, _): impactGenerator(style).prepare()
        case .selection: selectionGenerator.prepare()
        case .notification: notificationGenerator.prepare()
        case .none: break
        }
    }

    public func play(_ feel: HapticFeel) {
        switch feel.fallback {
        case .impact(let style, let intensity): impactGenerator(style).impactOccurred(intensity: intensity)
        case .selection: selectionGenerator.selectionChanged()
        case .notification(let kind): notificationGenerator.notificationOccurred(Self.notificationType(kind))
        case .none: break
        }
    }

    public func gestureEnded() {}
    public func stop() {}

    private func impactGenerator(_ style: SystemFeedback.ImpactStyle) -> UIImpactFeedbackGenerator {
        if let made = impactGenerators[style] { return made }
        let made = UIImpactFeedbackGenerator(style: Self.impactStyle(style))
        impactGenerators[style] = made
        return made
    }

    private static func impactStyle(_ style: SystemFeedback.ImpactStyle) -> UIImpactFeedbackGenerator.FeedbackStyle {
        switch style {
        case .light: .light
        case .medium: .medium
        case .heavy: .heavy
        case .soft: .soft
        case .rigid: .rigid
        }
    }

    private static func notificationType(_ kind: SystemFeedback.NotificationKind) -> UINotificationFeedbackGenerator.FeedbackType {
        switch kind {
        case .success: .success
        case .warning: .warning
        case .error: .error
        }
    }
}
#endif
