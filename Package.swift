// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Coquille",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Coquille"),
        .testTarget(name: "CoquilleTests", dependencies: ["Coquille"]),
    ]
)
