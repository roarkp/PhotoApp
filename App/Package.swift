// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TetherApp",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(name: "TetherApp", targets: ["TetherApp"]) // placeholder to compile sources
    ],
    dependencies: [
        .package(path: "../")
    ],
    targets: [
        .target(
            name: "TetherApp",
            dependencies: ["TetherKit"],
            path: "Sources"
        )
    ]
)