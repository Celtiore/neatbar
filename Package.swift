// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "NeatBar",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "NeatBar", path: "Sources/NeatBar"),
        .testTarget(name: "NeatBarTests", dependencies: ["NeatBar"], path: "Tests/NeatBarTests"),
    ]
)
