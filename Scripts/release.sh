#!/bin/zsh
set -euo pipefail
cd "${0:A:h}/.."
: "${SIGNING_IDENTITY:?Set Developer ID Application identity}"
: "${NOTARY_PROFILE:?Set a notarytool Keychain profile}"
out="${BUILD_DIR:-$PWD/build/release}"
mkdir -p "$out"
xcodebuild -project HoopPreview.xcodeproj -scheme HoopPreviewMac -configuration Release -destination 'generic/platform=macOS' -archivePath "$out/HoopPreview.xcarchive" CODE_SIGN_IDENTITY="$SIGNING_IDENTITY" 'ARCHS=arm64 x86_64' archive
app="$out/HoopPreview.xcarchive/Products/Applications/Hoop Preview.app"
codesign --verify --deep --strict --verbose=2 "$app"
ditto -c -k --keepParent "$app" "$out/HoopPreview.zip"
xcrun notarytool submit "$out/HoopPreview.zip" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$app"
spctl --assess --type execute --verbose=2 "$app"
hdiutil create -volname "Hoop Preview" -srcfolder "$app" -ov -format UDZO "$out/HoopPreview.dmg"
codesign --sign "$SIGNING_IDENTITY" --timestamp "$out/HoopPreview.dmg"
xcrun notarytool submit "$out/HoopPreview.dmg" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$out/HoopPreview.dmg"
shasum -a 256 "$out/HoopPreview.dmg" > "$out/SHA256SUMS"
