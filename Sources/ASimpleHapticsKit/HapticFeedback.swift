import Foundation

/// An app's haptics: it names its own events (an enum), says what each feels like, and calls `play` when one happens.
/// Another app skins the kit with its own events and feels; the mechanism stays here.
///
///     let haptics = HapticFeedback<AppHaptic>(feel: { event in
///         switch event {
///         case .saved: .swell(intensity: 0.5, sharpness: 0.2, duration: 0.12, fallback: .impact(.soft))
///         }
///     })
///     haptics.play(.saved)
@MainActor
public final class HapticFeedback<Event> {
    private let feel: (Event) -> HapticFeel
    private let player: HapticPlaying
    private let setting: HapticSetting

    /// `player` defaults to the best this device has (`HapticPlayers.forThisDevice`).
    public init(feel: @escaping (Event) -> HapticFeel, player: HapticPlaying? = nil, setting: HapticSetting = HapticSetting()) {
        self.feel = feel
        self.player = player ?? HapticPlayers.forThisDevice()
        self.setting = setting
    }

    /// The person's on/off switch, kept in user defaults; on until turned off.
    public var isEnabled: Bool {
        get { setting.isOn }
        set {
            setting.isOn = newValue
            if !newValue { player.stop() }
        }
    }

    public func play(_ event: Event) {
        guard setting.isOn else { return }
        player.play(feel(event))
    }

    /// At touch-down or when a gesture begins, for the event the touch will most likely end in.
    public func prepare(for event: Event) {
        guard setting.isOn else { return }
        player.prepare(for: feel(event))
    }

    /// The touch `prepare` was for has ended.
    public func gestureEnded() {
        player.gestureEnded()
    }
}

/// The on/off switch's place in user defaults. An app shows it with `@AppStorage(setting.key)`, default true.
public struct HapticSetting: @unchecked Sendable {
    // UserDefaults is thread-safe but not marked Sendable.
    public let defaults: UserDefaults
    public let key: String

    public init(defaults: UserDefaults = .standard, key: String = "haptics") {
        self.defaults = defaults
        self.key = key
    }

    public var isOn: Bool {
        get { defaults.object(forKey: key) as? Bool ?? true }
        nonmutating set { defaults.set(newValue, forKey: key) }
    }
}
