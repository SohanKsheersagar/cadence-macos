// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Cadence",
    platforms: [.macOS(.v15)],
    products: [.library(name: "CadenceCore", targets: ["CadenceCore"]), .executable(name: "Cadence", targets: ["CadenceApp"])],
    targets: [
        .target(name: "CadenceCore"),
        .executableTarget(name: "CadenceApp", dependencies: ["CadenceCore"]),
        .executableTarget(name: "CadenceChecks", dependencies: ["CadenceCore"], path: "Tests/CadenceCoreTests")
    ],
    swiftLanguageModes: [.v5]
)
