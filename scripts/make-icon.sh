#!/usr/bin/env bash
# Regenerates Resources/AppIcon.icns from scripts/make-icon.swift.
set -euo pipefail
cd "$(dirname "$0")/.."
ICONSET="$(mktemp -d)/AppIcon.iconset"
swift scripts/make-icon.swift "$ICONSET"
mkdir -p Resources
iconutil -c icns -o Resources/AppIcon.icns "$ICONSET"
echo "Wrote Resources/AppIcon.icns"
