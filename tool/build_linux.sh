#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

FLUTTER_BIN="${FLUTTER_BIN:-flutter}"

"$FLUTTER_BIN" pub get
bash tool/patch_plugins.sh
"$FLUTTER_BIN" build linux --release

rm -rf dist/linux
mkdir -p dist/linux
cp -a build/linux/x64/release/bundle/. dist/linux/

echo "Linux bundle: dist/linux"
