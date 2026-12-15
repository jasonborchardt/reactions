// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ReactionCore",
    platforms: [.macOS(.v14)],
    products: [.library(name: "ReactionCore", targets: ["ReactionCore"])],
    targets: [
        .target(name: "ReactionCore"),
        .testTarget(name: "ReactionCoreTests", dependencies: ["ReactionCore"]),
    ]
)
