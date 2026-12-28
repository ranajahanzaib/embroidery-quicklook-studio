// swift-tools-version: 6.4
import PackageDescription
let package = Package(name: "HoopCatalog", platforms: [.macOS(.v15), .iOS(.v18)], products: [.library(name: "HoopCatalog", targets: ["HoopCatalog"])], dependencies: [.package(path: "../EmbroideryCore")], targets: [.target(name: "HoopCatalog", dependencies: [.product(name: "EmbroideryCore", package: "EmbroideryCore")]), .testTarget(name: "HoopCatalogTests", dependencies: ["HoopCatalog", .product(name: "EmbroideryCore", package: "EmbroideryCore")])])
