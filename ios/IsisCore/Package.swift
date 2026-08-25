// swift-tools-version: 6.0
import PackageDescription

// Portable core of the Isis iOS app. The SwiftUI, UserNotifications and
// URLSession adapters live in the Xcode app target; everything in this package
// compiles and tests on Linux as well as macOS/iOS.
let package = Package(
    name: "IsisCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "IsisDomain", targets: ["IsisDomain"]),
        .library(name: "IsisData", targets: ["IsisData"]),
        .library(name: "NegativeTheme", targets: ["NegativeTheme"])
    ],
    targets: [
        .target(name: "IsisDomain"),
        .target(name: "NegativeTheme"),
        .target(name: "IsisData", dependencies: ["IsisDomain"]),
        .testTarget(name: "IsisDomainTests", dependencies: ["IsisDomain"]),
        .testTarget(name: "IsisDataTests", dependencies: ["IsisData"]),
        .testTarget(name: "NegativeThemeTests", dependencies: ["NegativeTheme"])
    ],
    swiftLanguageModes: [.v5]
)
