# Build Music Jester

## Working versions

| Tool | Version |
| --- | --- |
| Flutter | 3.50.3 (Dart 3.14.3) |
| Android Gradle Plugin | 9.1.1 |
| Gradle | 9.3.1 |
| Kotlin (app) | 2.2.20 |
| Java | 21 (compile target 17) |
| Android SDK | platform 36, build-tools 36.0.0 |

`dynamic_color 1.9.0` and `audio_session 0.2.4` keep Kotlin 2.3.20 in
their own build scripts.

## Project files

- `android/settings.gradle.kts`: AGP 9.1.1, Kotlin 2.2.20.
- `android/gradle/wrapper/gradle-wrapper.properties`:
  `gradle-9.3.1-all.zip`.
- `android/gradle.properties`:
  - `android.builtInKotlin=false`
  - `android.newDsl=false`
  - `kotlin.jvm.target.validation.mode=warning`
- `android/app/build.gradle.kts`:
  - `namespace = "app.musicjester"`
  - `applicationId = "app.musicjester"`
  - top-level `kotlin { compilerOptions { jvmTarget = JVM_17 } }`
  - no `resValue` in `defaultConfig` or flavors.
- `android/app/src/main/res/values/strings.xml`:
  `<string name="app_name">Music Jester</string>`.
- `pubspec.yaml`: `dynamic_color: ^1.8.1` (resolves to 1.9.0).

## Build

```sh
flutter pub get
bash tool/patch_plugins.sh
flutter build apk --release --flavor stable \
  --target-platform android-arm64 \
  --android-skip-build-dependency-validation
```

Or:

```sh
FLUTTER_BIN=/path/to/flutter/bin/flutter bash tool/build_android.sh
```

`tool/build_android.sh` runs `flutter pub get`, `tool/patch_plugins.sh`,
the build, and copies the APK to `dist/`.

## Plugin patches (`tool/patch_plugins.sh`)

The script edits the pub cache. Run it after every `flutter pub get`.
Delete the pub cache and run it again if the plugin versions change.

- `file_picker 11.0.3` (`android/build.gradle`):
  Kotlin 1.8.22 -> 2.2.20; AGP 8.5.1 -> 9.1.1; always apply
  `org.jetbrains.kotlin.android`; always set `kotlinOptions.jvmTarget = 17`.
  The plugin skips the Kotlin Gradle Plugin on AGP 9 and assumes built-in
  Kotlin. With `android.builtInKotlin=false` its Kotlin source is not
  compiled.
- `audio_session 0.2.4` (`android/build.gradle.kts`):
  AGP 9.0.1 -> 9.1.1; always apply `org.jetbrains.kotlin.android`
  (remove the `agpMajor < 9` guard).
- `audiotags 1.4.5` (`android/build.gradle`):
  Kotlin 1.6.10 -> 2.2.20; AGP 7.1.2 -> 9.1.1; `compileSdk` 31 -> 36;
  `minSdk` 21 -> 24; Java and Kotlin target 1.8 -> 17.
- `receive_sharing_intent` (`android/build.gradle`):
  Kotlin 1.9.22 -> 2.2.20; AGP 7.3.1 -> 9.1.1; `compileSdk` 34 -> 36;
  `minSdk` 19 -> 24; add Java 17 and Kotlin 17 targets.
- `dynamic_color 1.9.0` (`android/build.gradle.kts`):
  AGP 8.13.1 -> 9.1.1; make sure `id("org.jetbrains.kotlin.android")` is
  in `plugins`.
- `media_kit 1.2.6` (`lib/src/player/native/player/real.dart`):
  `network-timeout` 5 -> 30 seconds. The Linux local stream server can take
  longer than 5 seconds to resolve the first YouTube request.

## Exact Android build errors

These are the errors that the versions above fix:

1. With AGP 8.11.1 and Flutter 3.50.3:

       > 'com.android.build.api.dsl.ApplicationDefaultConfig com.android.build.api.dsl.ApplicationExtension.getDefaultConfig()'

   Flutter 3.50.3's Gradle plugin expects AGP 9.1.1. Use AGP 9.1.1.

2. With AGP 9.1.1 and Gradle 9.1.0:

       > Minimum supported Gradle version is 9.3.1. Current version is 9.1.0.

   Use Gradle 9.3.1.

3. With AGP 9.1.1, Gradle 9.3.1 and `android.newDsl=false`:

       > Product Flavor beta contains custom resource values, but the feature is disabled.

4. After moving `resValue` to `defaultConfig`:

       > defaultConfig contains custom resource values, but the feature is disabled.

   Fix for 3 and 4: remove `resValue` from `defaultConfig` and the
   flavors. Put `app_name` in `strings.xml` instead.

5. Plugin errors the patches prevent:
   - `file_picker` on AGP 9 without the patch:
     `cannot find symbol FilePickerPlugin` (its Kotlin source is not
     compiled).
   - `audiotags`, `receive_sharing_intent` and `audio_session`:
     JVM target mismatch errors. The patch sets Java and Kotlin to 17.
     `kotlin.jvm.target.validation.mode=warning` also keeps the build
     from stopping on a mismatch.

## Linux build

```sh
FLUTTER_BIN=/path/to/flutter/bin/flutter bash tool/build_linux.sh
bash tool/package_deb.sh
```

`tool/build_linux.sh` runs `flutter pub get`, `tool/patch_plugins.sh` and
`flutter build linux --release`. `tool/package_deb.sh` builds the Debian
package and adds `vlc` as a dependency.

## Flatpak build

```sh
./build-flatpak.sh
```

- Manifest: `flatpak/app.musicjester.MusicJester.yml`.
- App ID: `app.musicjester.MusicJester`. Runtime: `org.freedesktop.Platform//26.08`.
- Modules: `mpv` with `libmpv` (plus luajit, libass, uchardet, libplacebo), the Flutter 3.50.3 SDK (`flatpak/flutter-sdk-3.50.3.json`), and the app.
- Flathub has no Flutter SDK extension, so the Flutter SDK is a pinned module that uses the `org.freedesktop.Sdk.Extension.llvm22` extension for clang.
- `flatpak/pubspec-sources.json` holds all pub packages from `pubspec.lock` and the Flutter tool's `flutter_tools/pubspec.lock` for offline builds.
- After a dependency change, run `python3 tool/update_flatpak_sources.py`. It rebuilds `pubspec-sources.json` and updates the mimalloc and audiotags URL and SHA-256 in the manifest from the plugin files in the pub cache. Add `--check` to test without writing. It needs PyYAML and the Flutter SDK (`FLUTTER_ROOT` or `flutter` on `PATH`).
- The Flatpak app ID is `app.musicjester.MusicJester`. The Linux app (`linux/CMakeLists.txt`) uses the same ID, so the window matches the desktop file (`StartupWMClass`). The Debian package and command are still `music-jester`.
- This manifest uses a local folder source (`type: dir`, `path: ..`). Flathub needs a `git` source for the app module instead.
- Flathub submission: run `python3 tool/prepare_flathub.py` after you push the release tag. It writes `dist/flathub/` with a manifest that uses the git tag and commit, plus the metainfo, desktop file, Flutter SDK json, `pubspec-sources.json` and `shared-modules`. Copy that folder into a branch of your `flathub/flathub` fork and open a pull request. Run the script again for each release.
- The script needs `flatpak-builder` or `org.flatpak.Builder`. It clears `repo/` and writes `dist/music-jester-v<version>-x86_64.flatpak`.

## Linux smoke test

```sh
bash tool/smoke_linux.sh
```

`tool/smoke_linux.sh` starts the built Linux app under a virtual display (`Xvfb :98`, no window is shown), waits until the log says `Generic streaming server started`, and then stops the app. It needs the release bundle (`flutter build linux --release`) or a path to an installed binary. The Quality Check workflow runs it in the `linux-smoke` job.

## Windows build

```sh
bash tool/build_windows.sh
```

- The Windows runner is in `windows/`. The app is 64-bit (`music-jester.exe`).
- `tool/build_windows.sh` finds the audiotags plugin in the pub cache, reads its version from the plugin's `CMakeLists.txt`, downloads `windows.tar.gz` and unpacks the DLL before the build.
- Zip `build/windows/x64/runner/Release` to share it.
- Installer: `windows/installer.iss` (Inno Setup 6). Build it after the release build from the source folder:

  ```pwsh
  ISCC.exe /DMyAppVersion=<version> windows\installer.iss
  ```

  It writes `dist/music-jester-v<version>-windows-x64-setup.exe`. It installs for the current user (`{autopf}`), adds a Start Menu shortcut, an optional desktop shortcut and an uninstall entry. The ISS file paths are relative to `windows/`. Set `OutputDir` to an absolute folder if you run it from another place.
- CI builds it on `windows-latest` (Inno Setup 6 is preinstalled; the step installs it with `choco` if missing) and adds `music-jester-v<version>-windows-x64-setup.exe` and `music-jester-v<version>-windows-x64.zip` to each release.

## Windows code signing

Current state: SignPath signing is not set up yet. The Windows installer and `music-jester.exe` are **not signed**. The `windows` job in `.github/workflows/build.yml` has optional SignPath signing steps that wait for this setup. They run only when the secret `SIGNPATH_API_TOKEN` and the repository variable `SIGNPATH_ORGANIZATION_ID` are set. Without them the job skips signing and uploads the unsigned installer as before. Windows SmartScreen can show "Windows protected your PC" because the file has no trusted publisher yet. Signing the installer is the fix.

### What signing does

- The file gets a digital signature from a trusted certificate authority. Windows shows the publisher name instead of "Unknown publisher".
- SmartScreen also checks reputation. A new certificate or a brand-new file can still show a warning until enough people download it. Signing removes the "unknown publisher" cause and lets reputation build.
- Sign the final `music-jester-v<version>-windows-x64-setup.exe`. You can also sign `music-jester.exe` inside `Release/` before the ZIP and installer are made, but the installer signature is the one users see first.

### Option 1: SignPath Foundation (free for open-source projects) - recommended

SignPath Foundation gives free code signing to open-source projects. It uses a certificate issued to SignPath Foundation, so the publisher is shown as SignPath Foundation. The private key stays in SignPath's hardware security module (HSM).

Apply at <https://signpath.org/apply.html>. Read the conditions at <https://signpath.org/terms.html> first:

- The project must use an OSI-approved open-source license with no commercial dual licensing. Music Jester is GPL-3.0.
- No proprietary components. Flutter and the pub packages are open source; check this for every new dependency.
- The project must be maintained, already released in the form to sign, and documented on its download page.
- The build must run in a GitHub Actions workflow on GitHub-hosted runners, and the file must be uploaded as a workflow artifact before it is submitted for signing.
- Sign only your own binaries, built from your own repository.

How it works after approval:

1. Create a SignPath organization, link the GitHub.com trusted build system, create a project for Music Jester, and add a signing policy (for example `release-signing`) and an artifact configuration for the installer `.exe`.
2. Add the API token as the repository secret `SIGNPATH_API_TOKEN` (Settings > Secrets and variables > Actions).
3. Add the repository variables under Settings > Secrets and variables > Actions > Variables:
   - `SIGNPATH_ORGANIZATION_ID` (required to turn signing on).
   - `SIGNPATH_PROJECT_SLUG` (optional, default `music-jester`).
   - `SIGNPATH_SIGNING_POLICY_SLUG` (optional, default `release-signing`).
4. Check the optional steps in the `windows` job of `.github/workflows/build.yml`:
   - `Check SignPath configuration` sets `enabled=true` only when both `SIGNPATH_API_TOKEN` and `SIGNPATH_ORGANIZATION_ID` are present. Otherwise the job logs that signing is off and keeps the unsigned installer.
   - `Upload unsigned installer for signing` uploads `dist/*windows-x64-setup.exe` as the workflow artifact `windows-installer-unsigned` with `archive: false`.
   - `Sign Windows installer` calls `signpath/github-action-submit-signing-request@v3` with `wait-for-completion: true` and writes the result to `dist/signed`. The job uses SignPath's default artifact configuration, so make that configuration match the installer `.exe`. If your configuration expects a ZIP, remove `archive: false` and name the root `<zip-file>`.
   - `Check signed installer and replace unsigned file` checks the Authenticode status with `Get-AuthenticodeSignature` and fails the job if the signature is not `Valid`. Then it copies the signed installer over the unsigned file in `dist/`, so the release job uploads the signed file and `sha256sum` hashes the signed file.
5. Test one tagged release: the installer properties and SmartScreen dialog should show the SignPath Foundation publisher. When signing is off, the build still succeeds and the installer stays unsigned.

SignPath documentation: <https://docs.signpath.io/trusted-build-systems/github> and <https://about.signpath.io/documentation/>.

### Option 2: Microsoft Artifact Signing (formerly Azure Trusted Signing) - paid

Microsoft's managed signing service gives a certificate in your name (organization) or your own name (individual developer). It works with `signtool` on Windows or a GitHub Actions workflow on `windows-latest`. No USB token is needed.

- Public Trust certificates are available to organizations in the US, Canada, EU, UK, Australia, New Zealand, Japan, South Korea, Singapore, Switzerland, Norway and Israel. Individual developers must be in the US or Canada.
- You need an Azure subscription and an identity validation. Organization validation needs the legal business details.
- Pricing is monthly per account, with Basic and Premium plans (signature quotas each month). See <https://azure.microsoft.com/en-us/pricing/details/trusted-signing/>.
- Setup: <https://learn.microsoft.com/en-us/azure/trusted-signing/quickstart>. Sign the installer after `ISCC.exe` makes it, using the Artifact Signing certificate profile.

### Option 3: Buy a code signing certificate from a certificate authority

Sectigo, DigiCert, Certum, SSL.com and others sell code signing certificates. Most are delivered on a USB token or in a cloud HSM. A USB token cannot be used by a GitHub-hosted runner, so you need a cloud signing service or a self-hosted runner with the token attached. Costs are yearly. Some authorities have cheaper open-source or individual options. A traditional certificate is issued to the person or company that buys it, not to the project.

### Signing locally (if you have a certificate)

With a `.pfx` file and `signtool.exe` (Windows SDK):

```pwsh
signtool sign /fd sha256 /tr http://timestamp.digicert.com /td sha256 /f cert.pfx /p <password> `
  dist/music-jester-v<version>-windows-x64-setup.exe
signtool verify /pa /v dist/music-jester-v<version>-windows-x64-setup.exe
```

Use your certificate authority's timestamp server URL in place of DigiCert's. Do not commit the `.pfx`, its password or the API token. Keep them in GitHub Actions secrets or a local folder outside the repository.

Inno Setup can also sign during the build with the `SignTool` directive in `windows/installer.iss`, but cloud signing through a GitHub Action after the build is simpler for CI.

## Music sources, radio and remote servers

- Jamendo is a free music source in the Free Music page. It needs a free client ID from <https://devportal.jamendo.com>. The user adds it in the Free Music page when Jamendo is selected. The ID is saved in the app settings and is not included in backups.

- Local Music scans a chosen folder, reads tags and cover art, and filters
  songs with the search box. Cover images are stored in
  `<app support>/local_art` and unused images are deleted.
- Radio uses the Radio Browser directory. Set the environment variable
  `MUSIC_JESTER_RADIO_URL` to use another directory address, for example a
  local test server. The default is `https://all.api.radio-browser.info`.
- Jellyfin and Navidrome (Subsonic) support albums, artists, playlists,
  album search and paged album loading. Plain `http://` server addresses
  are accepted only for localhost and private LAN addresses. The Android
  network config allows cleartext because Android cannot list IP ranges;
  `RemoteMusicService.normalizeServerUrl` enforces the rule for the app.
- Remote login tokens are saved encrypted. The 32-byte key is kept in the
  Linux Secret Service keyring when it is available; otherwise it is kept
  in `<app support>/remote_key.bin` with mode 600.

## Notes

- The build warns that the app and several plugins apply the Kotlin
  Gradle Plugin. Flutter 3.50.3 builds with this. A future Flutter
  version may require migration to built-in Kotlin.
- `tool/patch_plugins.sh` changes files under `~/.pub-cache`. Run it on
  every new machine.
- The APK is signed with `signing/music-jester-release.jks`. Copy the key
  and `key.properties` into `android/signing/` and `android/key.properties`
  before a release build.

## Playback and reliability (jester4)

- Playback errors retry twice, then skip to the next track (up to three
  skips). Audio focus loss, phone calls and headphone unplug pause playback
  and resume after a pause interruption.
- Downloads verify the total byte count, retry up to three times from the
  last received byte, check free space first and mark failed tracks as
  `FAILED`. The retry button downloads them again.
- Last.fm saves failed scrobbles in the Hive box `LASTFM_PENDING` and sends
  them when the network returns. Settings > Last.fm shows the queue.
- Settings > About > Diagnostics copies or clears the local log file
  (`<app support>/logs/music-jester.log`).
- After a restore, missing downloads can be linked again from a chosen
  folder.
- The queue, track and position are saved in the Hive box `PLAYBACK_STATE`
  and offered as "Continue playback?" on the next start.
- The Linux window remembers its size, position and maximized state. It has
  a tray icon with play, next, previous, show and quit items. Media keys
  work through the MPRIS service started on Linux.
- `.github/workflows/quality.yml` runs `flutter analyze` and `flutter test`.
  All plugin patches stay in `tool/patch_plugins.sh` and run from both build
  scripts and CI.
- `deprecated_member_use` is ignored in `analysis_options.yaml` because
  `m3e_collection 0.3.7` and `m3e_design 0.2.1` still use the old Flutter
  `ThemeData`. Remove the ignore when those packages support `material_ui`.
