// swift-tools-version: 5.9
// What PRIXIO knows without a screen: its trained models, the catalog, the search
// and the stores. `swift test` runs it anywhere, without an iPhone.

import PackageDescription

let package = Package(
    name: "PrixioCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [
        .library(name: "PrixioCore", targets: ["PrixioCore"]),
    ],
    targets: [
        .target(
            name: "PrixioCore",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "PrixioCoreTests",
            dependencies: ["PrixioCore"],
            resources: [.process("parity.json"), .process("Fixtures")]
        ),
    ]
)
