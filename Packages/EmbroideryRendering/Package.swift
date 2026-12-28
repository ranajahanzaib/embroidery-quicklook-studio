// swift-tools-version: 6.4
import PackageDescription
let package = Package(name: "EmbroideryRendering", platforms: [.macOS(.v15), .iOS(.v18)], products: [.library(name: "EmbroideryRendering", targets: ["EmbroideryRendering"])], dependencies: [.package(path: "../EmbroideryCore"), .package(path: "../HoopCatalog")], targets: [.target(name: "EmbroideryRendering", dependencies: [.product(name: "EmbroideryCore", package: "EmbroideryCore"), .product(name: "HoopCatalog", package: "HoopCatalog")])])
