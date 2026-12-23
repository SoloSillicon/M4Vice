// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "M4Vice",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .executable(name: "M4Vice", targets: ["M4Vice"]),
        .library(name: "M4ViceCore", targets: ["M4ViceCore"])
    ],
    targets: [
        .target(
            name: "M4ViceCore",
            path: "Sources/M4ViceCore"
        ),
        .executableTarget(
            name: "M4Vice",
            dependencies: ["M4ViceCore"],
            path: "Sources/M4Vice"
        ),
        .testTarget(
            name: "M4ViceTests",
            dependencies: ["M4ViceCore"],
            path: "Tests/M4ViceTests"
        )
    ]
)
