// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "StudioAppleTestKit",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .tvOS(.v17),
        .visionOS(.v1),
    ],
    products: [
        // Test-target-only utility library. Do not link into production App targets.
        .library(
            name: "StudioUITestKit",
            targets: ["StudioUITestKit"]
        ),
    ],
    targets: [
        .target(
            name: "StudioUITestKit",
            path: "Sources/StudioUITestKit"
        ),
        .testTarget(
            name: "StudioUITestKitTests",
            dependencies: ["StudioUITestKit"],
            path: "Tests/StudioUITestKitTests"
        ),
    ]
)
