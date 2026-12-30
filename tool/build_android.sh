#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

FLUTTER_BIN="${FLUTTER_BIN:-flutter}"
VERSION="$(sed -n 's/^version: \([^+]*\).*/\1/p' pubspec.yaml)"

"$FLUTTER_BIN" pub get
bash tool/patch_plugins.sh
"$FLUTTER_BIN" build apk --release --flavor stable --target-platform android-arm64 \
  --android-skip-build-dependency-validation

mkdir -p dist
cp build/app/outputs/flutter-apk/app-stable-release.apk \
  "dist/music-jester-v${VERSION}-arm64-v8a.apk"

echo "APK: dist/music-jester-v${VERSION}-arm64-v8a.apk"
