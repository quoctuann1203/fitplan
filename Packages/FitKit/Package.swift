// swift-tools-version: 6.0
import PackageDescription

let features = [
    "Onboarding", "Today", "Workout", "Library", "Schedule", "Progress", "Settings",
]
let featureTargets = features.map { "FitFeature\($0)" }

let package = Package(
    name: "FitKit",
    defaultLocalization: "vi",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(
            name: "FitKit",
            targets: ["FitCore", "FitContent", "FitData", "FitReminders", "FitDesign"]
                + featureTargets
        )
    ],
    targets: [
        // Pure logic: Foundation only.
        .target(name: "FitCore"),
        .target(
            name: "FitContent", dependencies: ["FitCore"],
            // Not "Resources": codesign rejects an iOS bundle with a top-level Resources folder.
            resources: [.copy("BundledContent")]),
        .target(name: "FitData", dependencies: ["FitCore"]),
        .target(name: "FitReminders", dependencies: ["FitCore"]),
        .target(name: "FitDesign"),

        .testTarget(name: "FitCoreTests", dependencies: ["FitCore"]),
        .testTarget(name: "FitContentTests", dependencies: ["FitContent"]),
        .testTarget(name: "FitDataTests", dependencies: ["FitData"]),
        .testTarget(name: "FitDesignTests", dependencies: ["FitDesign"]),
    ]
        + featureTargets.map { name in
            .target(
                name: name,
                dependencies: ["FitCore", "FitContent", "FitData", "FitReminders", "FitDesign"]
            )
        }
)
