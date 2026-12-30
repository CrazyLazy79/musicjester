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
    Map<String, dynamic> release(String tag, {String? apk, String? deb}) => {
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
