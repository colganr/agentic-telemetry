// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "AgenticWidget",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "AgenticWidget", targets: ["AgenticWidget"])
    ],
    targets: [
        .executableTarget(
            name: "AgenticWidget",
            path: "Sources/AgenticWidget"
        )
    ]
)
