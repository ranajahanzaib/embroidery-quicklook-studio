# Releasing

Run Scripts/release.sh with SIGNING_IDENTITY set to a Developer ID Application
identity and NOTARY_PROFILE set to a notarytool Keychain profile. The script
archives, verifies signatures, submits for notarization, staples, assesses,
creates a signed DMG and writes its checksum. Credentials stay in Keychain.
The script requires a configured signing team and valid distribution credentials.

After publishing the final DMG, set VERSION, RELEASE_URL and DMG_PATH and run
Scripts/make-cask.sh. Commit the resulting cask to your Homebrew tap. Verify
with `brew install --cask <tap>/hoop-preview`. The cask is intended for a
third-party tap.

CI runs on GitHub's `xcode-27` hosted macOS runner image. It verifies the
installed Xcode and Swift toolchain, runs both Swift package test suites, and
builds the macOS and iPad simulator apps.
Simulator tests require a matching CoreSimulator installation and iPad runtime.
