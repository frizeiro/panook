// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Panook",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Panook", targets: ["Panook"])
    ],
    targets: [
        .target(name: "PanookCore"),
        .executableTarget(
            name: "Panook",
            dependencies: ["PanookCore"]
        ),
        .testTarget(
            name: "PanookCoreTests",
            dependencies: ["PanookCore"]
        )
    ]
)
