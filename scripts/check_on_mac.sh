#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild -list -project BebaMo.xcodeproj
xcodebuild -project BebaMo.xcodeproj -scheme BebaMo -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/BebaMoDerivedData CODE_SIGNING_ALLOWED=NO build
