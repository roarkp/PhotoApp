// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TetherKit",
    platforms: [
        .iOS(.v16),
        .macOS(.v12)
    ],
    products: [
        .library(name: "TetherKit", targets: ["TetherKit"])
    ],
    targets: [
        .target(
            name: "TetherKit",
            path: "Sources/TetherKit"
        ),
        .testTarget(
            name: "TetherKitTests",
            dependencies: ["TetherKit"],
            path: "Tests/TetherKitTests"
        )
    ]
)