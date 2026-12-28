# Architecture

EmbroideryCore contains checked decoders, normalized commands and palette charts.
HoopCatalog owns rectangular and circular hoop calculations. HoopDesignSystem supplies shared
SwiftUI color tokens. EmbroideryRendering draws decoded coordinates in
Core Graphics. The macOS app, iPad app and Quick Look targets share these sources.
The Xcode project is generated from project.yml using XcodeGen. The independent
Swift packages support command-line development and tests.

The Xcode targets link the four local Swift packages through Swift Package Manager.
