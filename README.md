# Hoop Preview

Inspect your embroidery designs before you stitch.

Hoop Preview is an offline native macOS and iPadOS embroidery viewer. It reads DST, PES and JEF files without changing them. The macOS app includes Finder Quick Look and thumbnail extensions, an inspector, a folder browser, comparison, exports and app-indexed Spotlight search.

## Screenshots

![macOS overview with sample designs](Docs/screenshots/macos-overview.png)

The overview shows the included sample designs. The [design inspector](Docs/screenshots/macos-inspector.png) shows hoop clearance and thread blocks. [Light appearance](Docs/screenshots/macos-light-settings.png) shows workspace settings.

## Features

- Inspect stitch paths, thread blocks, dimensions and hoop clearance.
- Browse local designs, save favorites and compare files on macOS.
- Preview stitch playback and export visual representations.
- Use Finder Quick Look and thumbnails on macOS.

## Build

Install Xcode 27.3 and Swift 6.4.4. Open HoopPreview.xcodeproj or run

```sh
swift test --package-path Packages/EmbroideryCore
swift test --package-path Packages/HoopCatalog
xcodebuild -project HoopPreview.xcodeproj -scheme HoopPreviewMac -configuration Debug build
xcodebuild -project HoopPreview.xcodeproj -scheme HoopPreviewiPad -sdk iphonesimulator build
```

Select a signing team in Xcode for device installation. Run the iPad scheme on an iPad simulator or device. To use Finder previews, install the signed macOS app in Applications, open it once, then select a design and press Space. Finder extension registration is controlled by macOS.

## Quick start

Launch Hoop Preview and open a DST, PES or JEF design. Select a hoop in the inspector to check clearance, then use playback to follow the stitch path. The included files in `Fixtures/` provide sample designs.

## Format support

See [file formats](Docs/file-formats.md) for the current compatibility limits. The included original fixtures live under Fixtures. Thread charts and preview strokes are approximate. Confirm hoop dimensions with your machine.

## Architecture and privacy

See [architecture](Docs/architecture.md), [rendering](Docs/rendering-engine.md), [hoop fit](Docs/hoop-fit.md), [Spotlight](Docs/spotlight-integration.md), [testing](Docs/testing.md) and [releasing](Docs/releasing.md). Files are read locally. There is no account, backend, analytics or upload. The sandbox permits user-selected file access. Spotlight receives metadata for explicitly opened designs through the system index.

## Limitations

PES compatibility beyond the included v1 fixtures needs further validation. Preview colors are approximate, and hoop fit does not guarantee machine compatibility. Finder-wide Spotlight metadata importing is not included.

See [verification and limitations](Docs/verification.md) for integration checks and [releasing](Docs/releasing.md) for distribution requirements.

## Contributing

See [Contributing](CONTRIBUTING.md) for development and test guidance.

## License & Custom Work

[![Hire me](https://img.shields.io/badge/Open%20to%20work-work%40withrana.com-brightgreen)](mailto:work@withrana.com) [![LinkedIn](https://img.shields.io/badge/LinkedIn-workwithrana-0A66C2?style=flat&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/workwithrana)
[![Upwork](https://img.shields.io/badge/Upwork-Hire%20Me-14A800?style=flat&logo=upwork&logoColor=white)](https://www.upwork.com/freelancers/~01bbcf6edb91a8df5f)
[![Contra](https://img.shields.io/badge/Contra-Hire%20Me-000000?style=flat)](https://contra.com/ranajahanzaib/)

**License:** MIT, see [LICENSE](LICENSE). Free for personal, academic, and commercial use. The [pyembroidery license](Licenses/pyembroidery.txt) covers the referenced palette data.

**Author:** Rana Jahanzaib

**Need this built for your stack?** Email me what you’re working on: work@withrana.com
