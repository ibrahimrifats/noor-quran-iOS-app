// swift-tools-version: 6.0
// The app's code, as modules (targets). The arrows here are the architecture:
// features see ports (NoorData, NoorAudio, NoorRecitation…), never NoorNetwork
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
                "NoorAuth", "NoorAudio", "NoorRecitation", "NoorRecitationQuranLab", "NoorI18n", "NoorDesign",
                "NoorReminders", "NoorAnalyticsFirebase",
                "FeatureHome", "FeatureReader", "FeatureOnboarding",
                "FeatureLearn", "FeatureDashboard", "FeatureProfile",
                "FeatureRamadan", "FeatureFeedback",
            ]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/Quran-Lab/tajweedformer-apple", from: "4.1.0"),
        // Pinned exactly (ADR 0006): analytics only, through the FirebaseAnalyticsCore product (no ad ID). ADR 0007.
        .package(url: "https://github.com/firebase/firebase-ios-sdk", exact: "13.3.0"),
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
            resources: [
                .copy("Resources/surahs.json"),
                .copy("Resources/app-config.json"),
                .copy("Resources/DefaultQuran"),
            ]
        ),
        .target(name: "NoorAuth", dependencies: ["NoorModel", "NoorCommon"]),
        // Adapter: local notifications (UNUserNotificationCenter) behind NoorData's ReminderScheduler.
        .target(name: "NoorReminders", dependencies: ["NoorModel", "NoorData"]),
        // Adapter: Google Analytics for Firebase behind NoorData's AnalyticsTracker (ADR 0007).
        .target(
            name: "NoorAnalyticsFirebase",
            dependencies: [
                "NoorModel",
                "NoorData",
                .product(name: "FirebaseCore", package: "firebase-ios-sdk"),
                .product(name: "FirebaseAnalyticsCore", package: "firebase-ios-sdk"),
            ]
        ),
        .target(name: "NoorAudio", dependencies: ["NoorModel", "NoorCommon"]),
        .target(name: "NoorRecitation", dependencies: ["NoorModel"]),
        .target(
            name: "NoorRecitationQuranLab",
            dependencies: [
                "NoorModel",
                "NoorCommon",
                "NoorRecitation",
                .product(name: "TajweedFormer", package: "tajweedformer-apple"),
            ],
            resources: [
                .copy("Resources/TajweedTable"),
            ]
        ),
        .target(name: "NoorI18n", dependencies: ["NoorModel"], resources: [.process("Resources")]),
        .target(name: "NoorDesign", dependencies: ["NoorModel"], resources: [.copy("Resources/Fonts")]),

        // Features: screens. Each depends on ports, design and text only.
        .target(name: "FeatureHome", dependencies: ["NoorModel", "NoorData", "NoorDesign", "NoorI18n"]),
        .target(name: "FeatureReader", dependencies: ["NoorModel", "NoorData", "NoorRecitation", "NoorDesign", "NoorI18n"]),
        .target(name: "FeatureOnboarding", dependencies: ["NoorModel", "NoorData", "NoorAuth", "NoorDesign", "NoorI18n"]),
        .target(name: "FeatureLearn", dependencies: ["NoorModel", "NoorData", "NoorDesign", "NoorI18n"]),
        .target(name: "FeatureDashboard", dependencies: ["NoorModel", "NoorData", "NoorDesign", "NoorI18n"]),
        .target(name: "FeatureProfile", dependencies: ["NoorModel", "NoorData", "NoorAuth", "NoorRecitation", "NoorDesign", "NoorI18n"]),
        .target(name: "FeatureRamadan", dependencies: ["NoorModel", "NoorData", "NoorDesign", "NoorI18n"]),
        .target(name: "FeatureFeedback", dependencies: ["NoorModel", "NoorData", "NoorDesign", "NoorI18n"]),

        // Tests
        .testTarget(name: "NoorNetworkTests", dependencies: ["NoorNetwork"]),
        .testTarget(name: "NoorStorageTests", dependencies: ["NoorStorage"]),
        .testTarget(
            name: "NoorDataTests",
            dependencies: ["NoorData", "NoorNetwork", "NoorStorage"],
            resources: [.copy("Fixtures")]
        ),
        .testTarget(name: "NoorAuthTests", dependencies: ["NoorAuth", "NoorModel"]),
        .testTarget(name: "NoorModelTests", dependencies: ["NoorModel"]),
        .testTarget(name: "NoorAudioTests", dependencies: ["NoorAudio"]),
        .testTarget(name: "NoorI18nTests", dependencies: ["NoorI18n"]),
        .testTarget(name: "NoorDesignTests", dependencies: ["NoorDesign", "NoorModel"]),
        .testTarget(name: "FeatureProfileTests", dependencies: ["FeatureProfile", "NoorRecitation", "NoorData", "NoorModel", "NoorAuth"]),
        .testTarget(name: "FeatureOnboardingTests", dependencies: ["FeatureOnboarding", "NoorAuth", "NoorData", "NoorModel"]),
        .testTarget(name: "FeatureReaderTests", dependencies: ["FeatureReader", "NoorData", "NoorModel", "NoorRecitation"]),
        .testTarget(name: "FeatureRamadanTests", dependencies: ["FeatureRamadan", "NoorData", "NoorModel"]),
        .testTarget(name: "NoorRecitationTests", dependencies: ["NoorRecitation", "NoorModel"]),
        .testTarget(
            name: "NoorRecitationQuranLabTests",
            dependencies: ["NoorRecitationQuranLab"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
