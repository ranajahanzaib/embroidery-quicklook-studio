// swift-tools-version: 6.4
import PackageDescription
let package = Package(name: "EmbroideryCore", platforms: [.macOS(.v15), .iOS(.v18)], products: [.library(name: "EmbroideryCore", targets: ["EmbroideryCore"])], targets: [.target(name: "EmbroideryCore"), .testTarget(name: "EmbroideryCoreTests", dependencies: ["EmbroideryCore"])])
