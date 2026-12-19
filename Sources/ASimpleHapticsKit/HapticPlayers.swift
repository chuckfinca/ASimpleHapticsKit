@preconcurrency import CoreHaptics
#if canImport(UIKit)
import UIKit
#endif

public enum HapticPlayers {
    /// Core Haptics where the hardware supports it; UIKit's generators on an iPhone where it doesn't (and on the iPhone
    /// simulator, where they are silent); nothing on an iPad or a Mac, which have no haptics hardware.
    @MainActor
    public static func forThisDevice() -> HapticPlaying {
        if CHHapticEngine.capabilitiesForHardware().supportsHaptics { return CoreHapticsPlayer() }
        #if canImport(UIKit) && !targetEnvironment(macCatalyst)
        if UIDevice.current.userInterfaceIdiom == .phone { return SystemFeedbackPlayer() }
        #endif
        return SilentHapticPlayer()
    }
}
