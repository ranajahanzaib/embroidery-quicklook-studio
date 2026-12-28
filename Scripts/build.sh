#!/bin/zsh
set -euo pipefail
cd "${0:A:h}/.."
xcodebuild -project HoopPreview.xcodeproj -scheme HoopPreviewMac -configuration "${CONFIGURATION:-Debug}" -derivedDataPath "${BUILD_DIR:-$PWD/build}" "$@" build
