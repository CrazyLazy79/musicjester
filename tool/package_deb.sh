#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="$(sed -n 's/^version: \([^+]*\).*/\1/p' pubspec.yaml)"
ARCH="amd64"
BUNDLE="build/linux/x64/release/bundle"
ROOT="$(mktemp -d /tmp/music-jester-deb.XXXXXX)"
trap 'rm -rf "$ROOT"' EXIT

if [ ! -x "$BUNDLE/music-jester" ]; then
  echo "Build the Linux bundle first: tool/build_linux.sh" >&2
  exit 1
fi

mkdir -p "$ROOT/DEBIAN" \
  "$ROOT/opt/music-jester" \
  "$ROOT/usr/bin" \
  "$ROOT/usr/share/applications" \
  "$ROOT/usr/share/icons/hicolor/256x256/apps" \
  "$ROOT/usr/share/doc/music-jester"

cp -a "$BUNDLE/." "$ROOT/opt/music-jester/"

cat > "$ROOT/usr/bin/music-jester" <<'EOF'
#!/bin/sh
exec /opt/music-jester/music-jester "$@"
EOF
chmod 755 "$ROOT/usr/bin/music-jester"

cat > "$ROOT/usr/share/applications/music-jester.desktop" <<'EOF'
[Desktop Entry]
Name=Music Jester
Comment=Music player
Exec=/opt/music-jester/music-jester
Icon=music-jester
StartupWMClass=app.musicjester.MusicJester
Terminal=false
Type=Application
Categories=AudioVideo;Audio;Player;
EOF

cp assets/images/icon_256.png \
  "$ROOT/usr/share/icons/hicolor/256x256/apps/music-jester.png"
cp LICENSE "$ROOT/usr/share/doc/music-jester/copyright"
cp NOTICE "$ROOT/usr/share/doc/music-jester/NOTICE"
cp PRIVACY.md "$ROOT/usr/share/doc/music-jester/PRIVACY.md"

cat > "$ROOT/DEBIAN/control" <<EOF
Package: music-jester
Version: $VERSION
Section: sound
Priority: optional
Architecture: $ARCH
Depends: libgtk-3-0, libmpv2 | libmpv1, libstdc++6, vlc
Maintainer: Music Jester <noreply@musicjester.app>
Description: Music Jester
 A fork of Gyawun Music with its own identity, Last.fm scrobbling,
 an Android home-screen widget and a Linux desktop build.
EOF

chmod 755 "$ROOT" "$ROOT/DEBIAN"
find "$ROOT" -type d -exec chmod 755 {} +
find "$ROOT" -type f -exec chmod 644 {} +
chmod 755 "$ROOT/usr/bin/music-jester" "$ROOT/opt/music-jester/music-jester"

mkdir -p dist
dpkg-deb --build "$ROOT" "dist/music-jester_${VERSION}_${ARCH}.deb"
echo "Debian package: dist/music-jester_${VERSION}_${ARCH}.deb"
