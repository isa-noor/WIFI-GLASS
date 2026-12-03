// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "WiFiGlass",
    platforms: [.macOS("26.0")],
    targets: [
        .executableTarget(
            name: "WiFiGlass",
            path: "Sources/WiFiGlass",
            linkerSettings: [
                .linkedFramework("CoreWLAN"),
                .linkedFramework("CoreLocation"),
            ]
        )
    ],
    swiftLanguageModes: [.v5]
)
