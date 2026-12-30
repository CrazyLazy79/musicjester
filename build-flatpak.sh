#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

APP_ID="app.musicjester.MusicJester"
MANIFEST="flatpak/${APP_ID}.yml"
VERSION="$(sed -n 's/^version: \([^+]*\).*/\1/p' pubspec.yaml)"
BUILD_DIR="build-dir"
REPO_DIR="repo"
OUT_FILE="dist/music-jester-v${VERSION}-x86_64.flatpak"

if command -v flatpak-builder >/dev/null 2>&1; then
  FB=(flatpak-builder)
elif flatpak info --user org.flatpak.Builder >/dev/null 2>&1 ||
     flatpak info org.flatpak.Builder >/dev/null 2>&1; then
  FB=(flatpak run --command=flatpak-builder org.flatpak.Builder)
else
  echo "flatpak-builder is not installed." >&2
  echo "Install it, or run: flatpak install --user flathub org.flatpak.Builder" >&2
  exit 1
fi

echo "Building Flatpak ${APP_ID} ${VERSION}"
# Start with a clean repo so old builds do not pile up.
rm -rf "$REPO_DIR"
"${FB[@]}" --force-clean --disable-rofiles-fuse --repo="$REPO_DIR" "$BUILD_DIR" "$MANIFEST"

mkdir -p dist
flatpak build-bundle \
  --arch=x86_64 \
  --runtime-repo=https://flathub.org/repo/flathub.flatpakrepo \
  "$REPO_DIR" "$OUT_FILE" "$APP_ID"

echo "Flatpak bundle: $OUT_FILE"
