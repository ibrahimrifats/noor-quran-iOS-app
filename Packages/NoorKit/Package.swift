// swift-tools-version: 6.0
// The app's code, as modules (targets). The arrows here are the architecture:
// features see ports (NoorData, NoorAudio, NoorRecitation), never NoorNetwork
// or NoorStorage, and nothing in core imports a feature. The compiler
// enforces it: a target can only import what it lists. docs/architecture.md.
import PackageDescription

let package = Package(
    name: "NoorKit",
    defaultLocalization: "en",
    platforms: [.iOS(.v17)],
    products: [
        // One product so the app links a single package; it can import each module.
        .library(
            name: "NoorKit",
            targets: [
                "NoorCommon", "NoorModel", "NoorNetwork", "NoorStorage", "NoorData",
                "NoorAudio", "NoorRecitation", "NoorI18n", "NoorDesign",
                "FeatureHome",
            ]
        ),
    ],
    targets: [
        // Core
        .target(name: "NoorCommon"),
        .target(name: "NoorModel"),
        .target(name: "NoorNetwork", dependencies: ["NoorCommon"]),
        .target(name: "NoorStorage"),
        .target(
            name: "NoorData",
            dependencies: ["NoorModel", "NoorCommon", "NoorNetwork", "NoorStorage"],
            resources: [.copy("Resources/surahs.json"), .copy("Resources/app-config.json")]
        ),
        .target(name: "NoorAudio", dependencies: ["NoorModel", "NoorCommon"]),
        .target(name: "NoorRecitation", dependencies: ["NoorModel"]),
        .target(name: "NoorI18n", dependencies: ["NoorModel"], resources: [.process("Resources")]),
        .target(name: "NoorDesign"),

        // Features: screens. Each depends on ports, design and text only.
        .target(name: "FeatureHome", dependencies: ["NoorModel", "NoorData", "NoorDesign", "NoorI18n"]),

        // Tests
        .testTarget(name: "NoorNetworkTests", dependencies: ["NoorNetwork"]),
        .testTarget(name: "NoorStorageTests", dependencies: ["NoorStorage"]),
        .testTarget(
            name: "NoorDataTests",
            dependencies: ["NoorData", "NoorNetwork", "NoorStorage"],
            resources: [.copy("Fixtures")]
        ),
        .testTarget(name: "NoorAudioTests", dependencies: ["NoorAudio"]),
        .testTarget(name: "NoorI18nTests", dependencies: ["NoorI18n"]),
    ]
)
