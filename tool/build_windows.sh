#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

FLUTTER_BIN="${FLUTTER_BIN:-flutter}"

# SHA-256 of windows.tar.gz from audiotags v1.4.5. Update this value together
# with a new audiotags version.
AUDIOTAGS_SHA256="5a4da19dc305f891c7ab50d7062762548f6ad0162292e1ccf1659f99644846f6"

"$FLUTTER_BIN" pub get
bash tool/patch_plugins.sh

# audiotags downloads its Windows DLL during the CMake step. Do it here
# instead, because CMake cannot extract the archive through the plugin
# symlink folder.
source "$(dirname "$0")/find_pub_cache.sh"
AUDIOTAGS_VERSION="$(awk '
  $0 ~ /^  audiotags:$/ { found=1; next }
  found && /^  [^ ]/ { exit }
  found && $1 == "version:" { gsub(/"/, "", $2); print $2; exit }
' pubspec.lock)"
if [ -z "$AUDIOTAGS_VERSION" ]; then
  echo "Could not read the audiotags version from pubspec.lock" >&2
  exit 1
fi
AUDIOTAGS_DIR="$PUB/hosted/pub.dev/audiotags-${AUDIOTAGS_VERSION}/windows"
if [ ! -d "$AUDIOTAGS_DIR" ]; then
  echo "audiotags ${AUDIOTAGS_VERSION} not found in $PUB/hosted/pub.dev" >&2
  exit 1
fi
VERSION="$(sed -n 's/^set(Version "\(.*\)")$/\1/p' "$AUDIOTAGS_DIR/CMakeLists.txt")"
if [ -z "$VERSION" ]; then
  echo "Could not read the audiotags version from $AUDIOTAGS_DIR/CMakeLists.txt" >&2
  exit 1
fi
if [ ! -f "$AUDIOTAGS_DIR/windows.tar.gz" ]; then
  curl -fL --retry 3 -o "$AUDIOTAGS_DIR/windows.tar.gz" \
    "https://github.com/erikas-taroza/audiotags/releases/download/v${VERSION}/windows.tar.gz"
fi
# Always check the archive before it is extracted or used.
echo "${AUDIOTAGS_SHA256}  windows.tar.gz" |
  (cd "$AUDIOTAGS_DIR" && sha256sum -c -)
(cd "$AUDIOTAGS_DIR" && tar -xzf windows.tar.gz)

"$FLUTTER_BIN" build windows --release

echo "Windows app: build/windows/x64/runner/Release"
echo "Zip that folder to share it. Run music-jester.exe inside it."
