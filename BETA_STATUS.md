# Music Jester beta status

Updated: 31 December 2026
Latest build: `v2.0.18-jester11`

Music Jester is in beta. Some features may not work or may change. Keep a backup of your data.

## Fixed

- **Security and privacy (in `v2.0.18-jester11`):** saved queues no longer keep server stream URLs or login values for Subsonic and Jellyfin. The player builds the stream URL from the remote ID at play time and adds the cover login when it loads the queue. Old saved queues are cleaned on load, and the old login bytes are removed from the saved queue file. Free online music tracks keep their public stream URL and still play and restore. Android backup is off, and backup rules exclude all app data. Backups leave out the YouTube visitor ID and API key.
- **Offline first start (in `v2.0.18-jester11`):** the app opens without network on a first start. Home shows its normal error and loads the YouTube client values when the network returns. Tests pass. Needs a real phone test.
- **Server address check (in `v2.0.18-jester11`):** plain `http://` is accepted only for real local IPv6 ranges (`fc00::/7`, `fe80::/10`) and private IPv4 or local names. Names such as `fcbank.com` are no longer treated as local. Tests pass.
- **Home and update checks (in `v2.0.18-jester11`):** a late Home response or continuation no longer replaces a newer Home load. The update loading dialog closes only itself, so a back press cannot close the Settings page. Tests pass.
- **Home widget and releases (in `v2.0.18-jester11`):** widget buttons send controls to the Music Jester player over an app-only channel, not global media keys. The widget and boot receivers are not exported. The release job now waits for the quality check. The Windows build checks the audiotags DLL archive hash, and the plugin patch script finds installed plugin versions. Needs a real phone test for the widget. The Windows installer is still unsigned (see Pending).
- **Country search (in `v2.0.18-jester11`):** the country section now searches `Top songs in <country>`. A live check on 31 December 2026 returned 30 song results for United States, India and Nigeria.
- **MPV queue errors (Linux):** big queues no longer fill the log with `playlist-move` errors. The app adds all queue songs first, then moves them only when needed. Tested with a 126-song queue: 0 errors.
- **Update check:** Settings > About > Check for updates compares the app version with the latest GitHub release. It shows the right file for your platform (`.apk` for Android, `.deb` or `.flatpak` for Linux, `.exe` installer for Windows, with the portable `.zip` as a fallback for releases that have no installer).
- **Check for problems:** Settings > About > Check for problems tests four things: network, stream server, storage and settings write. Each line shows PASS or FAIL. The Copy button copies the results to share in a bug report.
- **Desktop shortcuts:** Space plays or pauses. Left and Right arrows go to the previous or next song. `/` opens Search and puts the cursor in the search box.
- **Offline and light theme:** checked live on Linux. Offline Home now shows a friendly error and a Retry button. Light theme screens show good contrast.
- **Phone test fixes:** found during real phone testing.
  - No "Continue playback?" popup when the app starts on Android. Saved queues stay under Settings > Player > Saved queues.
  - Songs start faster. The stream lookup now uses one YouTube client first, not two in a row.
- **Store listing files:** the old Gyawun icon and screenshots are removed from `fastlane`. The new descriptions and icon are in place.
- **Share logs:** Settings > About > Share logs copies the app version, device info (phone model and Android version, Windows edition, or Linux distro), the OS version and the last 200 log lines.
  - Checked on the `v2.0.18-jester8` Debian package on Linux Mint: the copied text shows `Music Jester 2.0.18-jester8`, `Build: 2227`, `Platform: linux`, `Device: Linux Mint 27`, the Linux kernel line and the log lines.
  - Checked on the `v2.0.18-jester8` Flatpak: the button works and copies the text. The `Device:` line showed `Freedesktop SDK 26.08 (Flatpak runtime)`, not the host Linux name. The fix is in `v2.0.18-jester10`: the Flatpak now reads the host name from `/run/host/os-release`. Needs a check on a real Flatpak install.
  - Not checked on a phone yet (see Pending).
- **Flatpak (Linux):** app ID `app.musicjester.MusicJester`, a manifest with `libmpv` and the Flutter 3.50.4 SDK, and a fixed `build-flatpak.sh`. The Flatpak reads only Music, Downloads and Pictures (read-only), and it hides "Play in VLC". The last released bundle builds and starts on Linux; the Flutter 3.50.4 manifest has not been built as a Flatpak in this update.
- **Check of `v2.0.18-jester8` on Linux:** installed the Debian package and the Flatpak on this Linux Mint PC. Both start and show version `2.0.18-jester8` on the About page. In a song menu, the Flatpak shows no "Play in VLC" item. The Debian package shows "Play in VLC" (VLC is installed).
- **Windows build:** 64-bit Windows ZIP with `music-jester.exe`, built by CI, checked on a real Windows PC.
- **Offline downloads and playback (in `v2.0.18-jester10`):** downloaded songs and local files play when the phone has no network. A queue keeps only the songs that can play offline. The app shows a clear message when a song, radio station or queue needs the network. Tests pass. Needs a real phone test (see Pending).
- **Saved lyrics (in `v2.0.18-jester10`):** lyrics are saved on the device after the first load. They still show when offline. Each song has its own timing offset, and a tap on a lyric line jumps to that time. Tests pass. Needs a real phone test (see Pending).
- **Android Auto offline search (in `v2.0.18-jester10`):** the Android Auto search finds downloaded songs when the phone has no network and starts them. When online, it uses YouTube Music first and falls back to downloaded songs. Needs a real phone and car test (see Pending).
- **Android Auto (in `v2.0.18-jester10`):** the Android build now uses a Music Jester audio handler. It lets the car screen browse Favourites, Playlists and Downloads, play a song or playlist, and use search. The playback controls work from the car screen and the media notification. This needs a test on a phone and a car or the Android Auto desktop head unit.
- **Unified search (in `v2.0.18-jester10`):** one search box finds local files, downloads, YouTube Music and remote server songs. Each source can be turned on or off, and the choice is saved. Local files and downloads remove duplicate results. Search stays fast offline: Streaming and Remote servers are skipped and marked as skipped.
- **Download storage controls (in `v2.0.18-jester10`):** the Downloads page shows total download size and lets you delete several downloads at once or choose a new download folder.
- **Local folder auto refresh (in `v2.0.18-jester10`):** the local music folder rescans on app start and watches for file changes, so local search stays current without a manual scan. Scans now run in steps and keep cached song data and cover art when a file is missing.
- **More unified search fixes (in `v2.0.18-jester10`):** search has source, type and length filters, recent searches, Play all and Shuffle actions, and download actions on result tiles. Video results show in the same list and the type filter finds them. Search reads more duration formats for local, remote and video results. Skipped sections refresh when the network returns. Late results do not replace a newer search.
- **Library health (in `v2.0.18-jester10`):** a new Library health page shows broken downloads and missing local songs. It has repair actions, reports deleted downloads as broken, and lets you remove a cached missing song. Cached missing songs keep their cover art and show again until you remove them or their file returns.
- **Better playback and queues (in `v2.0.18-jester10`):** saved queues now keep mixed local, downloaded, remote and streamed songs. Stop keeps saved queues, and a queue restored at launch does not add a history entry. A failed song or queue retries when the network returns. Playlists and albums have Shuffle buttons. Gapless playback, crossfade and a downloads-first playback option are in Player settings. The Android playback service stops when the task is swiped away.
- **Desktop mini player and media keys (in `v2.0.18-jester10`):** desktop mini mode has a compact player with cover art, song text, previous, play/pause, next, a seek slider with times, and an exit button. Linux and Windows support the native mini window and media keys. The Windows build now sends the empty argument that the media key channel requires. Needs a real Windows test (see Pending).
- **Safer backup and restore (in `v2.0.18-jester10`):** restoring a backup replaces the current favourites, playlists, history and downloads instead of keeping old items. The app checks the backup before it changes data and rolls back if restore fails. Backup now covers search and lyrics settings. Restore dialogs are translated, and long backup subtitles wrap to two lines on narrow screens.
- **Translations and large text (in `v2.0.18-jester10`):** all new search, Library health and player strings are translated in English, Spanish, French, Hindi, Italian, Turkish and Urdu. Missing older strings were added. Search filters, Library health actions, Player settings and the bottom player now fit large text.
- **Resource cleanup (in `v2.0.18-jester10`):** the player and local folder watcher close their resources safely. The mini player now has one owner, and its state stays when the app switches views.
- **Windows installer (in `v2.0.18-jester9`):** an Inno Setup installer (`-windows-x64-setup.exe`) with Start Menu shortcut, optional desktop shortcut and an uninstall entry in Apps & features. CI builds it and adds it to the release. The in-app update check on Windows picks the installer, with the ZIP as a fallback for old releases. The setup file must be tested on a real Windows PC.
- **Jamendo (Free Music, in `v2.0.18-jester9`):** new free music source. Each user adds a free Jamendo client ID in the Free Music page. The key stays out of backups. A real search with a key is not tested yet.
- **Linux smoke test in CI:** Quality Check now builds the Linux release and starts it under a virtual display. It fails if the app stops or the stream server does not start.
- **Flathub preparation:** `tool/prepare_flathub.py` writes `dist/flathub/` with a manifest that uses the git tag and commit, plus the extra files Flathub needs.
- **Update path checked:** the `v2.0.18-jester7` Flatpak showed the "Update Available" dialog for `v2.0.18-jester8` when it started. The dialog listed all jester8 files with hashes. Tests confirm that release parsing accepts the next release after `jester10` and picks each platform file: `.apk`, `.deb`, `.flatpak`, Windows `.exe` installer and `.zip` fallback.

## Pending

- **Offline downloads on a real phone:** test downloaded songs and local files with the network off. Check that a queue plays only the offline songs, and check the message for a song or station that needs the network.
- **Saved lyrics on a real phone:** open a song with lyrics while online, then open it again with the network off and check that the lyrics show. Change the timing offset for one song, tap a lyric line to jump to that time, and check that the offset stays after a restart.
- **Android Auto offline search on a real phone and car:** connect a real phone to a car screen or the Android Auto desktop head unit. Turn off the phone network, search in Android Auto, and check that downloaded songs show and play.
- **Real phone screenshots:** `fastlane/.../phoneScreenshots/` is empty until Music Jester screenshots come from a real phone. A short note in that folder explains this.
- **Jamendo API key:** the source is in `main`, but each user needs a free Jamendo client ID. A real search with a key is not tested yet.
- **Windows check:** the `v2.0.18-jester11` Windows installer and ZIP come from CI. Test them on a real Windows PC. Check the installer shortcuts, the uninstall entry, media keys, mini mode and that the app starts.
- **Phone check of the new build:** `v2.0.18-jester11` needs a test on a real phone to confirm faster song start, Share logs, offline downloads, saved lyrics, Android Auto, saved queue restore, remote server playback after the login change, and the Home widget buttons. The APK is package `app.musicjester`, version `2.0.18-jester11` (`2230`), arm64.
- **Windows installer signing:** the installer is unsigned, so SmartScreen may show a warning. The repository now has the SignPath code signing policy and installer artifact configuration. External setup is still needed: apply to SignPath Foundation, create the SignPath project and signing policy, and set `SIGNPATH_API_TOKEN` and `SIGNPATH_ORGANIZATION_ID`. Tagged releases now fail if SignPath is not configured, so no new unsigned installer is published. See [Windows code signing](BUILD.md#windows-code-signing) in `BUILD.md`.

## How to send feedback

1. Open **Settings > About > Share logs**. The app copies the app version, device info and recent log lines.
2. Open **Settings > About > Report a Music Jester bug**. Fill in the form. Paste the copied text.
3. You can also open **Settings > About > Check for problems**, tap **Run again**, then **Copy results**, and paste the results too.
4. For ideas, open a feature request: <https://github.com/CrazyLazy79/musicjester/issues/new?template=feature_request.yml>

Please name the app version (found in Settings > About) and the phone or Linux version.
