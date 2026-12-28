# Verification and limitations

## Automated checks

Run the Swift package tests and the macOS UI test scheme described in
[Testing](testing.md). The UI tests cover opening a fixture, the workspace and
appearance selection. Build the iPad scheme with an iPad simulator destination
to run its UI tests.

## Local verification

On macOS with Xcode 27.3 and Swift 6.4.4, the macOS Debug and iPad simulator
builds succeeded with code signing disabled. The EmbroideryCore and HoopCatalog
suites passed all eight tests, including decoding the included fixtures.

The macOS app launched from the build products. The UI test command stalled
before reporting test results and was interrupted. Quick Look thumbnail generation
also stalled. Window capture was denied by the host's screen capture permissions.
The screenshots in [the README](../README.md) are existing application captures.
UI automation, Finder integration and iPad interaction still need verification
in a compatible interactive environment.

## Compatibility

The included fixtures cover DST, JEF and PES v1. Other PES signatures are
recognized, and simple thread headers are parsed, but broader real-world
coverage and custom thread mapping need validation. See [File formats](file-formats.md).

Preview colors and thread strokes are approximations. Machine-specific
compatibility depends on the usable sewing area. Confirm it in the machine
manual.

## System integration

Quick Look thumbnail generation can be checked with `qlmanage -t`. Verify
Spacebar previews and thumbnails in Finder with the host app closed. Check
Spotlight search after opening a design. Finder-wide metadata importing is not
included.

iPad interaction, accessibility, signing, notarization and clean-install
Gatekeeper behavior require verification on compatible Apple hardware and,
for distribution, valid Developer ID credentials. See [Releasing](releasing.md).
