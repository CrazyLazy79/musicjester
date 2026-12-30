# Install Music Jester

> **Beta:** Music Jester is in beta. It is under active development. Some
> features may not work or may change. Keep a backup of your data.

## Linux Mint (64-bit)

[Download the Debian package](https://github.com/CrazyLazy79/musicjester/releases/download/v2.0.18-jester10/music-jester_2.0.18-jester10_amd64.deb) and install it:

```sh
sudo apt install ./music-jester_2.0.18-jester10_amd64.deb
```

Start it from the application menu or with:

```sh
music-jester
```

VLC is installed as a dependency. To listen in VLC, open a song menu or the
full player page and select **Play in VLC**. The app's own player also works.

Debian package SHA-256:
`a7906ed1972c088b8abbf34ab634d051ad3dcf7a741742fdd2fa30429ee419b4`

To remove it:

```sh
sudo apt remove music-jester
```

## Flatpak (Linux, 64-bit)

[Download the Flatpak bundle](https://github.com/CrazyLazy79/musicjester/releases/download/v2.0.18-jester10/music-jester-v2.0.18-jester10-x86_64.flatpak) and install it:

```sh
flatpak install --user ./music-jester-v2.0.18-jester10-x86_64.flatpak
flatpak run app.musicjester.MusicJester
```

- Flatpak app ID: `app.musicjester.MusicJester`
- It uses the Flathub runtime `org.freedesktop.Platform//26.08`.
- It can read your Music, Downloads and Pictures folders (read-only) to scan local music. Downloads and settings stay in the app's own data folder.
- "Play in VLC" is hidden in the Flatpak build, because the sandbox has no VLC.

Flatpak SHA-256:
`3e47488ce6a35887cf89e08405c2985ab1ae7cae1618004f64f186ea1fc31a5e`

## Windows (64-bit)

**Installer (recommended):** [Download the Windows installer](https://github.com/CrazyLazy79/musicjester/releases/download/v2.0.18-jester10/music-jester-v2.0.18-jester10-windows-x64-setup.exe) and run it. It installs Music Jester for your user, adds a Start Menu shortcut and an entry in **Apps & features** for removal. The installer is unsigned, so Windows SmartScreen may show a warning. Signing is not set up yet. See [Windows code signing](BUILD.md#windows-code-signing) in `BUILD.md` for the planned signing steps.

Windows installer SHA-256:
`e760d2738eeb7484c1036c35b4babb956d636228ab202e1b383874cb477d5d7a`

**Portable ZIP:** [Download the Windows ZIP](https://github.com/CrazyLazy79/musicjester/releases/download/v2.0.18-jester10/music-jester-v2.0.18-jester10-windows-x64.zip). Unzip the whole folder and run `music-jester.exe` inside it. The files are not signed, so Windows SmartScreen may show a warning.

Windows ZIP SHA-256:
`d92c18d7dcea3eade8926b06f0db065a3220eefcad2764c33da00afd88674c55`

## Android (arm64)

[Download the Android APK](https://github.com/CrazyLazy79/musicjester/releases/download/v2.0.18-jester10/music-jester-v2.0.18-jester10-arm64-v8a.apk). It is built from source and signed with the Music Jester release key:

```sh
adb install music-jester-v2.0.18-jester10-arm64-v8a.apk
```

- Package ID: `app.musicjester`
- Version: `2.0.18-jester10` (`2229`)
- App label: `Music Jester`
- Minimum Android: 7.0 (API 24)
- It has no broad storage permissions.
- It does not handle `music.youtube.com` links.
- It can be installed next to Gyawun Music.

APK SHA-256:
`fe556d6400ef86835b65df31911a417c7fa64e97f06972f1ec9e9939bce892ca`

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
