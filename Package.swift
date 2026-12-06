// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LiveLocApp",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(name: "LiveLocApp", targets: ["LiveLocApp"])
    ],
    dependencies: [],
    targets: [
        .target(
            name: "LiveLocApp",
            dependencies: [],
            path: "LiveLocApp",
            resources: [
                .process("Resources")
            ]
        )
    ]
)