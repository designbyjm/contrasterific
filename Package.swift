// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Contrasterific",
    products: [
        .library(name: "ContrastCore", targets: ["ContrastCore"])
    ],
    targets: [
        .target(name: "ContrastCore"),
        .testTarget(
            name: "ContrastCoreTests",
            dependencies: ["ContrastCore"]
        )
    ]
)
