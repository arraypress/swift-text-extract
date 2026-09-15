// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "swift-text-extract",
    platforms: [
        .macOS(.v14), .iOS(.v16), .tvOS(.v16), .watchOS(.v9), .visionOS(.v1),
    ],
    products: [
        .library(name: "TextExtract", targets: ["TextExtract"]),
    ],
    targets: [
        .target(name: "TextExtract"),
        .testTarget(name: "TextExtractTests", dependencies: ["TextExtract"]),
    ]
)
