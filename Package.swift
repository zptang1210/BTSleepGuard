// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "BTSleepGuard",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "BTSleepGuard",
            path: "Sources/BTSleepGuard"
        )
    ]
)
