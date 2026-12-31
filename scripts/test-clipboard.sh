#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname -s)" == Darwin ]] || { echo "This AppKit test requires macOS." >&2; exit 1; }
mkdir -p Build
xcrun swiftc -swift-version 5 -target arm64-apple-macosx14.0 -sdk "$(xcrun --show-sdk-path)" Sources/ClipboardBridge.swift Sources/ClipboardTests.swift -o Build/ClipboardTests
Build/ClipboardTests
