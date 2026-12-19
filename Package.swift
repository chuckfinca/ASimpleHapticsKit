// swift-tools-version: 6.0
// 6.0, as the other ASimple kits: every target builds in the Swift 6 language mode, so strict concurrency
// checking gives errors, not warnings. Needs Xcode 16 or later.

import PackageDescription

let package = Package(
    name: "ASimpleHapticsKit",
    platforms: [
        .iOS(.v16),
        // Only so `swift test` runs on a Mac, which has no haptics hardware: there the kit is silent.
        .macOS(.v13),
    ],
    products: [
        .library(
            name: "ASimpleHapticsKit",
            targets: ["ASimpleHapticsKit"]),
        // For an app's unit tests: `RecordingHapticPlayer` stands in for the hardware.
        .library(
            name: "ASimpleHapticsKitTesting",
            targets: ["ASimpleHapticsKitTesting"]),
    ],
    targets: [
        .target(
            name: "ASimpleHapticsKit"),
        .target(
            name: "ASimpleHapticsKitTesting",
            dependencies: ["ASimpleHapticsKit"]),
        .testTarget(
            name: "ASimpleHapticsKitTests",
            dependencies: ["ASimpleHapticsKit", "ASimpleHapticsKitTesting"]),
    ]
)
