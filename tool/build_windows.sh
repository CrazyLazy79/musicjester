#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

FLUTTER_BIN="${FLUTTER_BIN:-flutter}"

"$FLUTTER_BIN" pub get
bash tool/patch_plugins.sh
"$FLUTTER_BIN" build windows --release

echo "Windows app: build/windows/x64/runner/Release"
echo "Zip that folder to share it. Run music-jester.exe inside it."
