#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

FLUTTER_BIN="${FLUTTER_BIN:-flutter}"

"$FLUTTER_BIN" pub get
bash tool/patch_plugins.sh

# audiotags downloads its Windows DLL during the CMake step. Do it here
# instead, because CMake cannot extract the archive through the plugin
# symlink folder.
if [ -n "${PUB_CACHE:-}" ]; then
  PUB="$PUB_CACHE"
elif [ -d "$HOME/.pub-cache" ]; then
  PUB="$HOME/.pub-cache"
elif [ -n "${LOCALAPPDATA:-}" ] && [ -d "$LOCALAPPDATA/Pub/Cache" ]; then
  PUB="$LOCALAPPDATA/Pub/Cache"
else
  PUB="$HOME/.pub-cache"
fi
AUDIOTAGS="$PUB/hosted/pub.dev/audiotags-1.4.5/windows"
if [ -d "$AUDIOTAGS" ] && [ ! -f "$AUDIOTAGS/audiotags.dll" ]; then
  if [ ! -f "$AUDIOTAGS/windows.tar.gz" ]; then
    curl -fL -o "$AUDIOTAGS/windows.tar.gz" \
      "https://github.com/erikas-taroza/audiotags/releases/download/v1.4.5/windows.tar.gz"
  fi
  (cd "$AUDIOTAGS" && tar -xzf windows.tar.gz)
fi

"$FLUTTER_BIN" build windows --release

echo "Windows app: build/windows/x64/runner/Release"
echo "Zip that folder to share it. Run music-jester.exe inside it."
