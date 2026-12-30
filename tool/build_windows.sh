#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

FLUTTER_BIN="${FLUTTER_BIN:-flutter}"

"$FLUTTER_BIN" pub get
bash tool/patch_plugins.sh

# audiotags downloads its Windows DLL during the CMake step. Do it here
# instead, because CMake cannot extract the archive through the plugin
# symlink folder.
source "$(dirname "$0")/find_pub_cache.sh"
AUDIOTAGS_DIR=""
for dir in "$PUB"/hosted/pub.dev/audiotags-*; do
  if [ -d "$dir/windows" ]; then
    AUDIOTAGS_DIR="$dir/windows"
  fi
done
if [ -z "$AUDIOTAGS_DIR" ]; then
  echo "audiotags plugin not found in $PUB/hosted/pub.dev" >&2
  exit 1
fi
if [ ! -f "$AUDIOTAGS_DIR/audiotags.dll" ]; then
  VERSION="$(sed -n 's/^set(Version "\(.*\)")$/\1/p' "$AUDIOTAGS_DIR/CMakeLists.txt")"
  if [ -z "$VERSION" ]; then
    echo "Could not read the audiotags version from $AUDIOTAGS_DIR/CMakeLists.txt" >&2
    exit 1
  fi
  if [ ! -f "$AUDIOTAGS_DIR/windows.tar.gz" ]; then
    curl -fL -o "$AUDIOTAGS_DIR/windows.tar.gz" \
      "https://github.com/erikas-taroza/audiotags/releases/download/v${VERSION}/windows.tar.gz"
  fi
  (cd "$AUDIOTAGS_DIR" && tar -xzf windows.tar.gz)
fi

"$FLUTTER_BIN" build windows --release

echo "Windows app: build/windows/x64/runner/Release"
echo "Zip that folder to share it. Run music-jester.exe inside it."
