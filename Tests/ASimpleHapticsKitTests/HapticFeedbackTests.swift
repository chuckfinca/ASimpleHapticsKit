@preconcurrency import CoreHaptics
import XCTest
@testable import ASimpleHapticsKit
import ASimpleHapticsKitTesting

private enum TestHaptic: CaseIterable { case tick, thud }

@MainActor
final class HapticFeedbackTests: XCTestCase {
    private var defaults: UserDefaults!
    private var player: RecordingHapticPlayer!
    private let tick = HapticFeel.tap(intensity: 0.4, sharpness: 0.9, fallback: .selection)
    private let thud = HapticFeel.tap(intensity: 1, sharpness: 0.1, fallback: .impact(.heavy))

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: "HapticFeedbackTests-\(UUID().uuidString)")
        player = RecordingHapticPlayer()
    }

    private func haptics() -> HapticFeedback<TestHaptic> {
        HapticFeedback(feel: { [tick, thud] event in
            switch event {
            case .tick: tick
            case .thud: thud
            }
        }, player: player, setting: HapticSetting(defaults: defaults))
    }

    func testEachEventPlaysTheAppsFeelForIt() {
        let haptics = haptics()
        haptics.play(.tick)
        haptics.play(.thud)
        haptics.play(.tick)
        XCTAssertEqual(player.played, [tick, thud, tick])
    }

    func testPrepareAsksThePlayerToGetReadyForThatFeel() {
        let haptics = haptics()
        haptics.prepare(for: .thud)
        haptics.play(.thud)
        haptics.gestureEnded()
        XCTAssertEqual(player.calls, [.prepare(thud), .play(thud), .gestureEnded])
    }

    func testOnUntilTurnedOff() {
        XCTAssertTrue(haptics().isEnabled)
    }

    func testTurnedOffNothingPlaysOrPreparesAndTheHardwareIsLetGo() {
        let haptics = haptics()
        haptics.isEnabled = false
        haptics.prepare(for: .tick)
        haptics.play(.tick)
        XCTAssertEqual(player.calls, [.stop])
    }

    func testTheSwitchIsKeptInUserDefaults() {
        haptics().isEnabled = false
        XCTAssertEqual(defaults.object(forKey: "haptics") as? Bool, false)
        XCTAssertFalse(haptics().isEnabled, "a new instance reads it back")
        haptics().isEnabled = true
        haptics().play(.thud)
        XCTAssertEqual(player.played, [thud])
    }

    #if os(macOS)
    func testAMacGetsTheSilentPlayer() {
        XCTAssertTrue(HapticPlayers.forThisDevice() is SilentHapticPlayer)
    }
    #elseif targetEnvironment(simulator)
    func testAnIPhoneWithoutCoreHapticsGetsUIKitsFeedbackAndAnIPadSilence() {
        let player = HapticPlayers.forThisDevice()
        if UIDevice.current.userInterfaceIdiom == .phone {
            XCTAssertTrue(player is SystemFeedbackPlayer)
        } else {
            XCTAssertTrue(player is SilentHapticPlayer)
        }
    }
    #endif

    /// Made by hand where the hardware has no haptics, the Core Haptics player must stay quiet, not fail.
    func testCoreHapticsWithoutTheHardwareDoesNothingAndDoesntFail() {
        let player = CoreHapticsPlayer()
        player.prepare(for: tick)
        player.play(tick)
        player.play(thud)
        player.gestureEnded()
        player.stop()
    }
}

final class CoreHapticsPatternTests: XCTestCase {
    private func value(_ id: CHHapticEvent.ParameterID, of event: CHHapticEvent) -> Float? {
        event.eventParameters.first { $0.parameterID == id }?.value
    }

    func testATapIsOneTransientEventWithItsIntensityAndSharpness() {
        let feel = HapticFeel.tap(intensity: 0.3, sharpness: 0.8, fallback: .selection)
        let events = feel.pulses.map(CoreHapticsPattern.event)
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].type, .hapticTransient)
        XCTAssertEqual(events[0].relativeTime, 0)
        XCTAssertEqual(value(.hapticIntensity, of: events[0]), 0.3)
        XCTAssertEqual(value(.hapticSharpness, of: events[0]), 0.8)
        XCTAssertNoThrow(try CoreHapticsPattern.pattern(for: feel))
    }

    func testADoubleTapIsTwoTapsTheGapApart() {
        let feel = HapticFeel.doubleTap(intensity: 0.7, sharpness: 0.5, gap: 0.08, secondIntensity: 0.9, fallback: .impact(.medium))
        let events = feel.pulses.map(CoreHapticsPattern.event)
        XCTAssertEqual(events.map(\.type), [.hapticTransient, .hapticTransient])
        XCTAssertEqual(events.map(\.relativeTime), [0, 0.08])
        XCTAssertEqual(events.compactMap { value(.hapticIntensity, of: $0) }, [0.7, 0.9])
        XCTAssertNoThrow(try CoreHapticsPattern.pattern(for: feel))
    }

    func testASwellIsAContinuousEventThatRisesAndFalls() throws {
        let feel = HapticFeel.swell(intensity: 0.5, sharpness: 0.2, duration: 0.15, fallback: .impact(.soft))
        let event = CoreHapticsPattern.event(for: feel.pulses[0])
        XCTAssertEqual(event.type, .hapticContinuous)
        XCTAssertEqual(event.duration, 0.15, accuracy: 1e-9)
        let curve = try XCTUnwrap(CoreHapticsPattern.swellCurve(for: feel.pulses[0]))
        XCTAssertEqual(curve.parameterID, .hapticIntensityControl)
        XCTAssertEqual(curve.controlPoints.map(\.value), [0, 1, 0])
        XCTAssertEqual(curve.controlPoints.last?.relativeTime ?? 0, 0.15, accuracy: 1e-9)
        XCTAssertNoThrow(try CoreHapticsPattern.pattern(for: feel))
    }

    func testATapHasNoCurve() {
        XCTAssertNil(CoreHapticsPattern.swellCurve(for: .tap(intensity: 1, sharpness: 1)))
    }
}
