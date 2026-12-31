// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ZoneGuardCore",
    platforms: [
        .iOS(.v18),
        .watchOS(.v11),
        .macOS(.v15)
    ],
    products: [
        .library(name: "ZoneGuardShared", targets: ["ZoneGuardShared"])
    ],
    targets: [
        .target(
            name: "ZoneGuardShared",
            path: "ZoneGuardShared",
            exclude: ["Design"]
        ),
        .testTarget(
            name: "ZoneGuardTests",
            dependencies: ["ZoneGuardShared"],
            path: "ZoneGuardTests"
        )
    ]
)
