#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
command -v swiftc >/dev/null || { echo "A working Swift compiler is required." >&2; exit 1; }
mkdir -p Build
swiftc -swift-version 5 Sources/DeskModel.swift Sources/IslandMotion.swift Sources/ModelTests.swift -o Build/ModelTests
Build/ModelTests
