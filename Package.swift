// swift-tools-version:6.0
// Baro: a menu bar monitor for Apple Silicon Macs.
// Build with ./build.sh (Swift Package Manager only, no Xcode needed).
import PackageDescription

let package = Package(
    name: "Baro",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Baro",
            path: "Sources/Baro",
            linkerSettings: [.linkedFramework("IOKit")]
        )
    ],
    swiftLanguageModes: [.v5]
)
