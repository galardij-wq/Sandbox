// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "WazeWeatherTripCore",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "WazeWeatherTripCore",
            targets: ["WazeWeatherTripCore"]
        )
    ],
    targets: [
        .target(
            name: "WazeWeatherTripCore"
        ),
        .testTarget(
            name: "WazeWeatherTripCoreTests",
            dependencies: ["WazeWeatherTripCore"]
        )
    ]
)
