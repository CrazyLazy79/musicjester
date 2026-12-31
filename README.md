<div align="center">

![Music Jester Banner](cover.png)

# 🎵 Music Jester

**A fork of Gyawun Music**

> ⚠️ **Beta:** Music Jester is in beta. It is under active development. Some features may not work or may change. Keep a backup of your data.

> Music Jester is a separate build. It is not affiliated with or endorsed by the Gyawun project.

See [BETA_STATUS.md](BETA_STATUS.md) for what is fixed, what is pending and how to send feedback.

*A music player for YouTube Music and more, built with Flutter*

</div>

## ✨ About Music Jester

Music Jester is a music player for Android and Linux desktop. It plays music from YouTube Music, radio, local files and free music sources. It keeps your music, playlists, history and settings on your device.

It is a fork of [Gyawun Music](https://github.com/sheikhhaziq/gyawun_music) by Sheikh Haziq. Music Jester has its own app name, package ID, icon and settings. It does not share data with Gyawun, and it can be installed next to Gyawun.

## 🖼️ Screenshots

| Home | Genre page |
| --- | --- |
| ![Home](docs/screenshots/home.png) | ![Jazz genre page](docs/screenshots/genre-jazz.png) |
| **Player** | **Library** |
| ![Player](docs/screenshots/player.png) | ![Library](docs/screenshots/library.png) |
| **Free Music** | **Radio** |
| ![Free Music](docs/screenshots/free-music.png) | ![Radio](docs/screenshots/radio.png) |

These screenshots come from the Linux build, so Android may look a little different on small screens.

## 🚀 Features

### Core Experience
- 🎧 **Music Streaming** - Search and play songs from YouTube Music
- 🎼 **High-Quality Audio** - Adjustable audio quality to suit your preference
- 🌙 **Background Playback** - Keep the music playing while you multitask
- 💾 **Offline Downloads** - Save songs for offline listening. Downloaded songs and local files play with no network. The app shows a clear message when a song or queue needs the network.
- ⏰ **Sleep Timer** - Fall asleep to your favourite music with auto-stop

### Discovery & Organization
- 🔍 **Smart Search** - Find songs, artists, and playlists effortlessly
- ❤️ **Favourites** - Build your personal collection of beloved tracks
- 📝 **Custom Playlists** - Curate and organize music your way
- 🔄 **Flexible Queue** - Reorder songs on the fly
- 📜 **Listening History** - Never lose track of what you've played
- 📝 **Lyrics** - Sing along with synced lyrics from LRCLib. Lyrics are saved on the device after the first load, so they still show offline. Change the timing for each song, and tap a lyric line to jump to that time.

### Personalization
- 🎨 **Material You** - Dynamic theming that adapts to your style
- 🌓 **Dark Mode** - Easy on the eyes, day or night
- 🎚️ **Audio Enhancement** - Built-in equalizer and loudness enhancer
- 🌍 **Multi-Language Support** - Available in multiple languages
- 🎙️ **Podcast Support** - Stream your favourite podcasts alongside music

### Music Jester changes
- 🎵 **Last.fm Scrobbling** - Optional scrobbling with your own Last.fm API key
- 📱 **Android Home-Screen Widget** - Open the app and control playback from the home screen
- 🚗 **Android Auto** - Open Favourites, Playlists and Downloads on a car screen. The car search finds downloaded songs when the phone has no network.
- 🖥️ **Linux Desktop Build** - Debian package and Flatpak bundle with a desktop menu entry
- 🪟 **Windows Build** - 64-bit Windows installer (or portable ZIP) with `music-jester.exe`
- ▶️ **Play in VLC** - On Linux, send a song to your installed VLC player
- 📦 **Backup and Migrate** - Save or restore your data and import a Gyawun backup
- 🔒 **App-Specific Storage** - No broad storage permission on Android
- 🛟 **Playback Recovery** - Retries a failed stream, then skips to the next track
- 🎧 **Audio Focus** - Pauses for calls and phone interruptions, then resumes
- 📶 **Offline Scrobbles** - Saves Last.fm scrobbles when offline and sends them later
- 💾 **Continue Playback** - Offers to resume your queue and position after a restart
- 🖥️ **Desktop Tray and Media Keys** - Tray controls and MPRIS media keys on Linux
- 🩺 **Diagnostics** - Copy the local error log from Settings > About
- 📁 **Local Music** - Scan a folder on the device and search its songs
- 📻 **Internet Radio** - Browse and play stations from Radio Browser
- 🎸 **Genre Shortcuts** - Rock, Rap, Country, Pop, Jazz and more on Home, Radio and Free Music
- 📝 **More Playlist Actions** - Sort by title or artist, duplicate a playlist and clear it
- 🌐 **Free Music** - Search Audius, Openverse, Internet Archive, Deezer 30s previews, ccMixter and Jamendo
- 🖥️ **Jellyfin and Navidrome** - Connect to a Subsonic or Jellyfin server and browse albums, artists and playlists

## 📱 Installation

See [INSTALL.md](INSTALL.md) for the install steps and SHA-256 hashes for Android, Linux and Windows. The built releases are on the [releases page](https://github.com/CrazyLazy79/musicjester/releases).

Direct downloads for the latest release ([v2.0.18-jester11](https://github.com/CrazyLazy79/musicjester/releases/tag/v2.0.18-jester11)):
- [Android APK (arm64)](https://github.com/CrazyLazy79/musicjester/releases/download/v2.0.18-jester11/music-jester-v2.0.18-jester11-arm64-v8a.apk)
- [Linux Debian package (amd64)](https://github.com/CrazyLazy79/musicjester/releases/download/v2.0.18-jester11/music-jester_2.0.18-jester11_amd64.deb)
- [Linux Flatpak bundle (x86_64)](https://github.com/CrazyLazy79/musicjester/releases/download/v2.0.18-jester11/music-jester-v2.0.18-jester11-x86_64.flatpak)
- [Windows 64-bit installer](https://github.com/CrazyLazy79/musicjester/releases/download/v2.0.18-jester11/music-jester-v2.0.18-jester11-windows-x64-setup.exe)
- [Windows 64-bit portable ZIP](https://github.com/CrazyLazy79/musicjester/releases/download/v2.0.18-jester11/music-jester-v2.0.18-jester11-windows-x64.zip)
- [Source archive](https://github.com/CrazyLazy79/musicjester/releases/download/v2.0.18-jester11/music-jester-source-2.0.18-jester11.tar.gz)
- [All releases](https://github.com/CrazyLazy79/musicjester/releases)

## 🛠️ Building from Source

Music Jester uses Flutter 3.50.3. The Android build uses AGP 9.1.1, Gradle 9.3.1, Kotlin 2.2.20 and Android SDK platform 36. The Linux build needs the GTK 3 and mpv development packages.

```bash
# Install dependencies
flutter pub get

# Patch plugins for AGP 9 (run after every flutter pub get)
bash tool/patch_plugins.sh

# Build the Android APK
FLUTTER_BIN=/path/to/flutter/bin/flutter bash tool/build_android.sh

# Build the Linux app and Debian package
FLUTTER_BIN=/path/to/flutter/bin/flutter bash tool/build_linux.sh
bash tool/package_deb.sh
```

See [BUILD.md](BUILD.md) for the exact tool versions, plugin patches and build notes.

## 🤝 Contributing

Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) before you start.

## 🙏 Acknowledgments

Music Jester is based on [Gyawun Music](https://github.com/sheikhhaziq/gyawun_music), created by Sheikh Haziq and its contributors. Thank you to everyone who helped build the original project.

## ⚖️ Legal

**Disclaimer:** This project and its contents are not affiliated with, funded, authorized, endorsed by, or in any way associated with YouTube, Google LLC, or any of its affiliates and subsidiaries. Any trademark, service mark, trade name, or other intellectual property rights used in this project are owned by the respective owners.

Music Jester is an open-source project created for educational and personal use. Users are responsible for ensuring their usage complies with YouTube's Terms of Service and applicable laws in their jurisdiction.

## 🔏 Code signing policy

Free code signing provided by [SignPath.io](https://signpath.io), certificate by [SignPath Foundation](https://signpath.org).

Tagged releases require a signed Windows installer, signed through SignPath. Existing releases are unsigned while SignPath setup is still pending. See [CODE_SIGNING_POLICY.md](CODE_SIGNING_POLICY.md) for the team roles, privacy policy and signing scope, and [Windows code signing](BUILD.md#windows-code-signing) for the setup status.

## 📄 License

This project is licensed under the GNU General Public License v3.0. See the [LICENSE](LICENSE) file for details. See [NOTICE](NOTICE) for the changes in this fork. See [PRIVACY.md](PRIVACY.md) for the privacy policy.

---

<div align="center">

**Music Jester** · *Let the music play on*

[⬆ Back to Top](#-music-jester)

</div>
