# Install Music Jester

> **Beta:** Music Jester is in beta. It is under active development. Some
> features may not work or may change. Keep a backup of your data.

## Linux Mint (64-bit)

[Download the Debian package](https://github.com/CrazyLazy79/musicjester/releases/download/v2.0.18-jester5/music-jester_2.0.18-jester5_amd64.deb) and install it:

```sh
sudo apt install ./music-jester_2.0.18-jester5_amd64.deb
```

Start it from the application menu or with:

```sh
music-jester
```

VLC is installed as a dependency. To listen in VLC, open a song menu or the
full player page and select **Play in VLC**. The app's own player also works.

Debian package SHA-256:
`925f503a5bfc0012d41f2834091968fa59897dbe5b3c5cbdba946d638995ee9a`

To remove it:

```sh
sudo apt remove music-jester
```

## Android (arm64)

[Download the Android APK](https://github.com/CrazyLazy79/musicjester/releases/download/v2.0.18-jester5/music-jester-v2.0.18-jester5-arm64-v8a.apk). It is built from source and signed with the Music Jester release key:

```sh
adb install music-jester-v2.0.18-jester5-arm64-v8a.apk
```

- Package ID: `app.musicjester`
- Version: `2.0.18-jester5` (`2224`)
- App label: `Music Jester`
- Minimum Android: 7.0 (API 24)
- It has no broad storage permissions.
- It does not handle `music.youtube.com` links.
- It can be installed next to Gyawun Music.

APK SHA-256:
`e462a22fe3c04b08d0128928ef1f0cfbd93f8ee197cf250a64ee9e904a085d5f`

Signing certificate SHA-256:
`451ba00ffbd6479ee8a96d3a1d69b09077e49987b9d41af19b0b200d4e35e76b`

To move your data from Gyawun, export a backup in Gyawun, then open Music Jester
and go to Settings > Backup and storage > Migrate from Gyawun.

## Build Android from source

Use Flutter 3.50.3, Android Gradle Plugin 9.1.1, Gradle 9.3.1 and
Kotlin 2.2.20. The Android SDK must have platform 36 and build-tools 36.0.0.

```sh
flutter pub get
bash tool/patch_plugins.sh
flutter build apk --release --flavor stable \
  --target-platform android-arm64 \
  --android-skip-build-dependency-validation
```

Or use the build script:

```sh
FLUTTER_BIN=/path/to/flutter/bin/flutter bash tool/build_android.sh
```

`tool/patch_plugins.sh` patches these plugins in the pub cache for AGP 9:
`file_picker 11.0.3`, `audio_session 0.2.4`, `audiotags 1.4.5`,
`dynamic_color 1.9.0` and `receive_sharing_intent`. It also raises the
`media_kit` network timeout from 5 to 30 seconds for the Linux build.

## Build Linux from source

```sh
FLUTTER_BIN=/path/to/flutter/bin/flutter bash tool/build_linux.sh
bash tool/package_deb.sh
```

The Linux package depends on `vlc` for **Play in VLC**.

Release signing key files are private and are not in this repository. For a
signed release build, put `music-jester-release.jks` in
`android/signing/` and `key.properties` in `android/` before you build.
