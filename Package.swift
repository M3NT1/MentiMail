// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MentiMail",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "MentiMail",
            targets: ["MentiMail"]
        )
    ],
    dependencies: [
        // Add dependencies here as needed
    ],
    targets: [
        .executableTarget(
            name: "MentiMail",
            dependencies: [],
            path: "Sources"
        ),
        .testTarget(
            name: "MentiMailTests",
            dependencies: ["MentiMail"],
            path: "Tests"
        )
    ]
)
