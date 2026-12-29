// swift-tools-version:5.9
import PackageDescription

let settings: [SwiftSetting] = [.enableExperimentalFeature("StrictConcurrency")]

let package = Package(
    name: "ZeLayout",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "ZeLayoutCore", swiftSettings: settings),
        .executableTarget(name: "ZeLayout", dependencies: ["ZeLayoutCore"], swiftSettings: settings),
        .testTarget(name: "ZeLayoutCoreTests", dependencies: ["ZeLayoutCore"]),
    ]
)
