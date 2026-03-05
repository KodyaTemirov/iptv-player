// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "IPTVPlayer",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "IPTVPlayer", targets: ["IPTVPlayer"])
    ],
    dependencies: [
        .package(url: "https://github.com/tylerjonesio/vlckit-spm.git", from: "3.6.0")
    ],
    targets: [
        .executableTarget(
            name: "IPTVPlayer",
            dependencies: [
                .product(name: "VLCKitSPM", package: "vlckit-spm")
            ],
            path: "IPTVPlayer"
        )
    ]
)
