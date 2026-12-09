// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "BitTorrent",
    platforms: [
        .iOS(.v15),
        .macOS(.v12),
    ],
    products: [
        .library(name: "BitTorrent", targets: ["BitTorrent"]),
        .library(name: "BEncode", targets: ["BEncode"]),
    ],
    dependencies: [
        .package(url: "https://github.com/robbiehanson/CocoaAsyncSocket.git", from: "7.6.5"),
        .package(url: "https://github.com/AliSoftware/OHHTTPStubs.git", from: "9.1.0"),
    ],
    targets: [
        .target(name: "BEncode"),
        .target(
            name: "BitTorrent",
            dependencies: [
                "BEncode",
                .product(name: "CocoaAsyncSocket", package: "CocoaAsyncSocket"),
            ]
        ),
        .testTarget(
            name: "BEncodeTests",
            dependencies: ["BEncode"]
        ),
        .testTarget(
            name: "BitTorrentTests",
            dependencies: [
                "BitTorrent",
                "BEncode",
                .product(name: "OHHTTPStubs", package: "OHHTTPStubs"),
            ],
            resources: [.process("Resources")]
        ),
    ],
    swiftLanguageModes: [.v5]
)
