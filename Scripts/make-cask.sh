#!/bin/zsh
set -euo pipefail
: "${VERSION:?Set release version}"
: "${RELEASE_URL:?Set HTTPS release DMG URL}"
: "${DMG_PATH:?Set path to final notarized DMG}"
[[ "$VERSION" == <->.<->.<-> && "$RELEASE_URL" == https://* && "$RELEASE_URL" != *[\'\"]* ]] || exit 1
checksum=$(shasum -a 256 "$DMG_PATH" | cut -d ' ' -f 1)
cat > "${0:A:h}/../Distribution/Homebrew/hoop-preview.rb" <<CASK
cask "hoop-preview" do
  version "$VERSION"
  sha256 "$checksum"
  url "$RELEASE_URL"
  name "Hoop Preview"
  desc "Inspect embroidery designs"
  depends_on macos: ">= :sequoia"
  app "Hoop Preview.app"
end
CASK
