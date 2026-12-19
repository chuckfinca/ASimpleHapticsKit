@preconcurrency import CoreHaptics
import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// Plays feels through Core Haptics, on hardware that `CHHapticEngine.capabilitiesForHardware()` says supports it.
///
/// The engine:
/// - starts lazily, at the first `prepare` or `play`, and is kept started while a gesture is under way
///   (`prepare` … `gestureEnded`), so the taps of a drag or a held button aren't held up by starting it;
/// - stops itself `idleStopDelay` after the last use outside a gesture, and at once when the app goes to the
///   background, to save power; the next play starts it again;
/// - plays haptics only (`playsHapticsOnly`), made with no audio session (`init(audioSession: nil)`), so it neither
///   needs nor changes the app's audio session;
/// - when the system stops it (`stoppedHandler`: an interruption, an error) is started again at the next play;
///   when the haptic server resets (`resetHandler`), its pattern players are made again, as Apple requires.
///
/// Pattern players are made once per feel and reused, so playing makes no pattern.
@MainActor
public final class CoreHapticsPlayer: HapticPlaying {
    public var idleStopDelay: Duration = .seconds(10)

    private var engine: CHHapticEngine?
    private var engineCouldNotBeMade = false
    private var isEngineRunning = false
    private var gestureIsUnderway = false
    private var patternPlayers: [HapticFeel: CHHapticPatternPlayer] = [:]
    private var idleStop: Task<Void, Never>?
    private var backgroundObserver: NSObjectProtocol?

    public init() {
        #if canImport(UIKit)
        backgroundObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main
        ) { @Sendable [weak self] _ in
            MainActor.assumeIsolated { self?.stop() }
        }
        #endif
    }

    public func prepare(for feel: HapticFeel) {
        gestureIsUnderway = true
        idleStop?.cancel()
        guard startEngineIfNeeded() else { return }
        _ = patternPlayer(for: feel)
    }

    public func play(_ feel: HapticFeel) {
        guard startEngineIfNeeded(), let player = patternPlayer(for: feel) else { return }
        do {
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Most likely the engine stopped under us without the handler having run yet: start it next time.
            isEngineRunning = false
        }
        if !gestureIsUnderway { scheduleIdleStop() }
    }

    public func gestureEnded() {
        gestureIsUnderway = false
        scheduleIdleStop()
    }

    public func stop() {
        idleStop?.cancel()
        gestureIsUnderway = false
        guard isEngineRunning else { return }
        isEngineRunning = false
        engine?.stop(completionHandler: nil)
    }

    /// True if the engine is running, made and started if need be.
    private func startEngineIfNeeded() -> Bool {
        if isEngineRunning { return true }
        guard let engine = engineMadeIfNeeded() else { return false }
        do {
            try engine.start()
            isEngineRunning = true
        } catch {
            NSLog("ASimpleHapticsKit: the haptic engine didn't start: \(error)")
        }
        return isEngineRunning
    }

    private func engineMadeIfNeeded() -> CHHapticEngine? {
        if let engine { return engine }
        guard !engineCouldNotBeMade else { return nil }
        do {
            // No audio session, as Apple's documentation advises for an engine that plays only haptics: it then
            // doesn't follow, route or interrupt the app's own (`init(audioSession:)`).
            let made = try CHHapticEngine(audioSession: nil)
            made.playsHapticsOnly = true
            // The idle stop below is ours, so it can wait for a gesture to end; the system's would not.
            made.isAutoShutdownEnabled = false
            made.stoppedHandler = { @Sendable [weak self] reason in
                Task { @MainActor in self?.engineStopped(reason) }
            }
            made.resetHandler = { @Sendable [weak self] in
                Task { @MainActor in self?.engineReset() }
            }
            engine = made
            return made
        } catch {
            engineCouldNotBeMade = true
            NSLog("ASimpleHapticsKit: no haptic engine: \(error)")
            return nil
        }
    }

    private func patternPlayer(for feel: HapticFeel) -> CHHapticPatternPlayer? {
        if let made = patternPlayers[feel] { return made }
        guard let engine else { return nil }
        do {
            let made = try engine.makePlayer(with: CoreHapticsPattern.pattern(for: feel))
            patternPlayers[feel] = made
            return made
        } catch {
            NSLog("ASimpleHapticsKit: a feel couldn't be made into a pattern: \(error)")
            return nil
        }
    }

    private func engineStopped(_ reason: CHHapticEngine.StoppedReason) {
        isEngineRunning = false
    }

    /// The haptic server restarted: the engine must be started again and every pattern player made again.
    private func engineReset() {
        isEngineRunning = false
        patternPlayers.removeAll()
        if gestureIsUnderway { _ = startEngineIfNeeded() }
    }

    private func scheduleIdleStop() {
        idleStop?.cancel()
        let delay = idleStopDelay
        idleStop = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled, let self, !self.gestureIsUnderway else { return }
            self.stop()
        }
    }
}
