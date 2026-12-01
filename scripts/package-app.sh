#!/bin/bash
# Builds Contrasterific.app with Xcode. Run this on a Mac.
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "xcodebuild was not found. Install Xcode, open Contrasterific.xcodeproj, and press Run."
  exit 1
fi

xcodebuild \
  -project Contrasterific.xcodeproj \
  -scheme Contrasterific \
  -configuration Release \
  -derivedDataPath build/DerivedData \
  build

APP="$(find build/DerivedData/Build/Products -name 'Contrasterific.app' -type d | head -n 1)"
echo "Built ${APP}"
