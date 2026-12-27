// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "CountdownTimer",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "CountdownTimer", path: "App"),
        .testTarget(name: "UnitTests", dependencies: ["CountdownTimer"], path: "UnitTests"),
        .executableTarget(name: "OnScreenTests", path: "OnScreenTests", swiftSettings: [.swiftLanguageMode(.v5)]),
        .executableTarget(name: "FakeGame", path: "FakeGame"),
    ],
    swiftLanguageModes: [.v5, .v6]
)
