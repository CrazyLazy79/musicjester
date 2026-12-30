# Music Jester beta status

Updated: 30 December 2026
Latest build: `v2.0.18-jester8`

Music Jester is in beta. Some features may not work or may change. Keep a backup of your data.

## Fixed

- **MPV queue errors (Linux):** big queues no longer fill the log with `playlist-move` errors. The app adds all queue songs first, then moves them only when needed. Tested with a 126-song queue: 0 errors.
- **Update check:** Settings > About > Check for updates compares the app version with the latest GitHub release. It shows the right file for your platform (`.apk` for Android, `.deb` or `.flatpak` for Linux, `.zip` for Windows).
- **Check for problems:** Settings > About > Check for problems tests four things: network, stream server, storage and settings write. Each line shows PASS or FAIL. The Copy button copies the results to share in a bug report.
- **Desktop shortcuts:** Space plays or pauses. Left and Right arrows go to the previous or next song. `/` opens Search and puts the cursor in the search box.
- **Offline and light theme:** checked live on Linux. Offline Home now shows a friendly error and a Retry button. Light theme screens show good contrast.
- **Phone test fixes:** found during real phone testing.
  - No "Continue playback?" popup when the app starts on Android. Saved queues stay under Settings > Player > Saved queues.
  - Songs start faster. The stream lookup now uses one YouTube client first, not two in a row.
- **Store listing files:** the old Gyawun icon and screenshots are removed from `fastlane`. The new descriptions and icon are in place.
- **Share logs:** Settings > About > Share logs copies the app version, device info (phone model and Android version, Windows edition, or Linux distro), the OS version and the last 200 log lines.
- **Flatpak (Linux):** app ID `app.musicjester.MusicJester`, a manifest with `libmpv` and the Flutter 3.50.3 SDK, and a fixed `build-flatpak.sh`. The Flatpak reads only Music, Downloads and Pictures (read-only), and it hides "Play in VLC". The bundle builds and starts on Linux.
- **Windows build:** 64-bit Windows ZIP with `music-jester.exe`, built by CI.

## Pending

- **Real phone screenshots:** `fastlane/.../phoneScreenshots/` is empty until Music Jester screenshots come from a real phone. A short note in that folder explains this.
- **Jamendo:** a new free music source. Needs a free API key. Planned for later, after the core is stable.
- **Windows check:** the Windows ZIP comes from CI. It still needs a test on a real Windows PC.
- **Phone check of the new build:** `v2.0.18-jester8` still needs a test on a real phone to confirm faster song start and Share logs.

## How to send feedback

1. Open **Settings > About > Share logs**. The app copies the app version, device info and recent log lines.
2. Open **Settings > About > Report a Music Jester bug**. Fill in the form. Paste the copied text.
3. You can also open **Settings > About > Check for problems**, tap **Run again**, then **Copy results**, and paste the results too.
4. For ideas, open a feature request: <https://github.com/CrazyLazy79/musicjester/issues/new?template=feature_request.yml>

Please name the app version (found in Settings > About) and the phone or Linux version.
