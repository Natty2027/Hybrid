// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HybridMonetizationKit",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "HybridMonetizationKit", targets: ["HybridMonetizationKit"]),
        .executable(name: "HybridMonetizationDemo", targets: ["HybridMonetizationDemo"])
    ],
    targets: [
        .target(
            name: "HybridMonetizationKit",
            path: "Sources/HybridMonetizationKit"
        ),
        .executableTarget(
            name: "HybridMonetizationDemo",
            dependencies: ["HybridMonetizationKit"],
            path: "Examples/Demo"
        ),
        .testTarget(
            name: "HybridMonetizationKitTests",
            dependencies: ["HybridMonetizationKit"],
            path: "Tests/HybridMonetizationKitTests"
        )
    ]
)
