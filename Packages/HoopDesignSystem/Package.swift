// swift-tools-version: 6.4
import PackageDescription
let package = Package(name: "HoopDesignSystem", platforms: [.macOS(.v15), .iOS(.v18)], products: [.library(name: "HoopDesignSystem", targets: ["HoopDesignSystem"])], targets: [.target(name: "HoopDesignSystem")])
