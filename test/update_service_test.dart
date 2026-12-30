import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/update_service/update_service.dart';

void main() {
  group('compareAppVersions', () {
    test('compares base versions', () {
      expect(UpdateService.compareAppVersions('2.0.19-jester1', '2.0.18-jester9'), greaterThan(0));
      expect(UpdateService.compareAppVersions('2.0.18-jester5', '2.0.18-jester5'), 0);
    });

    test('compares jester numbers as numbers', () {
      expect(UpdateService.compareAppVersions('2.0.18-jester10', '2.0.18-jester5'), greaterThan(0));
      expect(UpdateService.compareAppVersions('v2.0.18-jester4', '2.0.18-jester5'), lessThan(0));
    });

    test('build suffix does not change order', () {
      expect(UpdateService.compareAppVersions('2.0.18-jester5+2224', '2.0.18-jester5+2223'), 0);
    });
  });

  group('parseUpdateRelease', () {
    Map<String, dynamic> release(
      String tag, {
      String? apk,
      String? deb,
      String? flatpak,
      String? windows,
      String? windowsSetup,
    }) => {
          'tag_name': tag,
          'name': 'Music Jester $tag',
          'body': 'Release notes',
          'published_at': '2026-12-30T00:00:00Z',
          'html_url': 'https://github.com/CrazyLazy79/musicjester/releases/tag/$tag',
          'draft': false,
          'assets': [
            if (apk != null)
              {'name': apk, 'browser_download_url': 'https://example.com/$apk'},
            if (deb != null)
              {'name': deb, 'browser_download_url': 'https://example.com/$deb'},
            if (flatpak != null)
              {
                'name': flatpak,
                'browser_download_url': 'https://example.com/$flatpak',
              },
            if (windows != null)
              {
                'name': windows,
                'browser_download_url': 'https://example.com/$windows',
              },
            if (windowsSetup != null)
              {
                'name': windowsSetup,
                'browser_download_url': 'https://example.com/$windowsSetup',
              },
          ],
        };

    test('returns newer release with platform file link', () {
      final body = jsonEncode([
        release('v2.0.18-jester4'),
        release('v2.0.18-jester5', apk: 'music-jester.apk', deb: 'music-jester.deb'),
      ]);
      final android = UpdateService.parseUpdateRelease(
        body,
        currentVersion: '2.0.18-jester4',
        android: true,
        linux: false,
      );
      expect(android, isNotNull);
      expect(android!.version, '2.0.18-jester5');
      expect(android.downloadUrl, 'https://example.com/music-jester.apk');
      final linux = UpdateService.parseUpdateRelease(
        body,
        currentVersion: '2.0.18-jester4',
        android: false,
        linux: true,
      );
      expect(linux!.downloadUrl, 'https://example.com/music-jester.deb');
    });

    test('picks the flatpak and windows files on those builds', () {
      final body = jsonEncode([
        release(
          'v2.0.18-jester7',
          apk: 'music-jester.apk',
          deb: 'music-jester.deb',
          flatpak: 'music-jester-x86_64.flatpak',
          windows: 'music-jester-windows-x64.zip',
        ),
      ]);
      final flatpak = UpdateService.parseUpdateRelease(
        body,
        currentVersion: '2.0.18-jester6',
        android: false,
        linux: true,
        flatpak: true,
      );
      expect(
        flatpak!.downloadUrl,
        'https://example.com/music-jester-x86_64.flatpak',
      );
      final windows = UpdateService.parseUpdateRelease(
        body,
        currentVersion: '2.0.18-jester6',
        android: false,
        linux: false,
        windows: true,
      );
      expect(
        windows!.downloadUrl,
        'https://example.com/music-jester-windows-x64.zip',
      );
    });

    test('picks the Windows setup exe over the ZIP', () {
      final body = jsonEncode([
        release(
          'v2.0.18-jester9',
          apk: 'music-jester-v2.0.18-jester9-arm64-v8a.apk',
          deb: 'music-jester_2.0.18-jester9_amd64.deb',
          flatpak: 'music-jester-v2.0.18-jester9-x86_64.flatpak',
          windows: 'music-jester-v2.0.18-jester9-windows-x64.zip',
          windowsSetup: 'music-jester-v2.0.18-jester9-windows-x64-setup.exe',
        ),
      ]);
      final windows = UpdateService.parseUpdateRelease(
        body,
        currentVersion: '2.0.18-jester8',
        android: false,
        linux: false,
        windows: true,
      );
      expect(
        windows!.downloadUrl,
        'https://example.com/music-jester-v2.0.18-jester9-windows-x64-setup.exe',
      );
    });

    test('offers jester8 files to jester4 and jester7 users', () {
      final body = jsonEncode([
        release(
          'v2.0.18-jester8',
          apk: 'music-jester-v2.0.18-jester8-arm64-v8a.apk',
          deb: 'music-jester_2.0.18-jester8_amd64.deb',
          flatpak: 'music-jester-v2.0.18-jester8-x86_64.flatpak',
          windows: 'music-jester-v2.0.18-jester8-windows-x64.zip',
        ),
        release(
          'v2.0.18-jester7',
          apk: 'music-jester-v2.0.18-jester7-arm64-v8a.apk',
        ),
      ]);
      for (final old in ['2.0.18-jester4', '2.0.18-jester7']) {
        expect(
          UpdateService.parseUpdateRelease(
            body,
            currentVersion: old,
            android: true,
            linux: false,
          )!.downloadUrl,
          endsWith('arm64-v8a.apk'),
        );
        expect(
          UpdateService.parseUpdateRelease(
            body,
            currentVersion: old,
            android: false,
            linux: true,
          )!.downloadUrl,
          endsWith('amd64.deb'),
        );
        expect(
          UpdateService.parseUpdateRelease(
            body,
            currentVersion: old,
            android: false,
            linux: true,
            flatpak: true,
          )!.downloadUrl,
          endsWith('x86_64.flatpak'),
        );
        expect(
          UpdateService.parseUpdateRelease(
            body,
            currentVersion: old,
            android: false,
            linux: false,
            windows: true,
          )!.downloadUrl,
          endsWith('windows-x64.zip'),
        );
      }
      expect(
        UpdateService.parseUpdateRelease(
          body,
          currentVersion: '2.0.18-jester8',
          android: true,
          linux: true,
        ),
        isNull,
      );
    });

    test('returns null when current version is latest', () {
      final body = jsonEncode([release('v2.0.18-jester5')]);
      final result = UpdateService.parseUpdateRelease(
        body,
        currentVersion: '2.0.18-jester5',
        android: true,
        linux: false,
      );
      expect(result, isNull);
    });
  });
}
