// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ChePDFMCP",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .executable(name: "ChePDFMCP", targets: ["ChePDFMCP"])
    ],
    dependencies: [
        .package(url: "https://github.com/PsychQuant/che-mcp-kit-swift.git", .upToNextMinor(from: "0.3.0"))
    ],
    targets: [
        .executableTarget(
            name: "ChePDFMCP",
            dependencies: [
                .product(name: "CheMCPKit", package: "che-mcp-kit-swift")
            ]
        ),
        .testTarget(name: "ChePDFMCPTests", dependencies: ["ChePDFMCP"])
    ]
)
