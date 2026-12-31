#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]] || { echo "The current app build requires Apple Silicon macOS (14+)." >&2; exit 1; }
./scripts/test-core.sh
APP="Build/Notch Desk.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/Info.plist "$APP/Contents/Info.plist"
xcrun swiftc -swift-version 5 -target arm64-apple-macosx14.0 -sdk "$(xcrun --show-sdk-path)" Sources/DeskModel.swift Sources/IslandMotion.swift Sources/ClipboardBridge.swift Sources/NotchDesk.swift -o "$APP/Contents/MacOS/NotchDesk"
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"
file "$APP/Contents/MacOS/NotchDesk"
