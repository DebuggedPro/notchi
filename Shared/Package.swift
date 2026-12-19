// swift-tools-version: 5.9
import PackageDescription

// PortalLink uses Network and CryptoKit, which ship with Apple platforms.
// The manifest omits that target on Linux so `swift test` can still build NotchCore.
var products: [Product] = [
    .library(name: "NotchCore", targets: ["NotchCore"])
]
var targets: [Target] = [
    .target(name: "NotchCore"),
    .testTarget(name: "NotchCoreTests", dependencies: ["NotchCore"])
]

#if !os(Linux)
products.append(.library(name: "PortalLink", targets: ["PortalLink"]))
targets.append(.target(name: "PortalLink", dependencies: ["NotchCore"]))
#endif

let package = Package(
    name: "NotchiShared",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: products,
    targets: targets
)
