// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "InteractiveIntro",
    // macOS is supported so the package's tests can run without a simulator.
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "InteractiveIntro", targets: ["InteractiveIntro"])
    ],
    targets: [
        .target(name: "InteractiveIntro"),
        .testTarget(name: "InteractiveIntroTests", dependencies: ["InteractiveIntro"])
    ]
)
