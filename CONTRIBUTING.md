# Contributing

Bug reports, format fixtures with clear licensing, and code contributions are
welcome. Please follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Development

Use Xcode 27.3 and Swift 6.4.4. Open `HoopPreview.xcodeproj` to build the
macOS and iPad apps. The project is generated from `project.yml` with XcodeGen.

Run the package tests before submitting a change.

```sh
swift test --package-path Packages/EmbroideryCore
swift test --package-path Packages/HoopCatalog
```

The `HoopPreviewMac` and `HoopPreviewiPad` schemes also include UI tests.
See [Testing](Docs/testing.md) for integration checks.

## Pull requests

Describe the behavior being changed and how it was verified. Include tests
for parser changes and document the provenance and license of any fixtures.
Use concise Conventional Commit messages when possible.

Report vulnerabilities privately as described in [Security](.github/SECURITY.md).
