// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "BlueFizz",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "BlueFizz",
            path: "Sources/BlueFizz"
        )
    ]
)
