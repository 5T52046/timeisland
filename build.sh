#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

xcodegen generate --quiet

xcodebuild \
  -project TimeIsland.xcodeproj \
  -scheme TimeIsland \
  -configuration Debug \
  -derivedDataPath build \
  build 2>&1 | tail -40

APP="build/Build/Products/Debug/TimeIsland.app"
codesign --force --deep --sign - "$APP" >/dev/null 2>&1
echo "APP=$APP"
