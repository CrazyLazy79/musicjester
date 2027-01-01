import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/update_service/models/update_info.dart';
import 'package:gyawun/services/update_service/update_service.dart';
import 'package:gyawun/services/update_service/widgets/update_dialog.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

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
      {'name': flatpak, 'browser_download_url': 'https://example.com/$flatpak'},
    if (windows != null)
      {'name': windows, 'browser_download_url': 'https://example.com/$windows'},
    if (windowsSetup != null)
      {
        'name': windowsSetup,
        'browser_download_url': 'https://example.com/$windowsSetup',
      },
  ],
};

UpdateService fakeService(
  String body, {
  int status = 200,
  String currentVersion = '2.0.18-jester10',
}) => UpdateService(
  client: MockClient((_) async => http.Response(body, status)),
  currentVersion: () async => currentVersion,
  android: true,
  linux: false,
);

Future<BuildContext> pumpTestApp(WidgetTester tester) async {
  late BuildContext captured;
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) {
            captured = context;
            return const SizedBox();
          },
        ),
      ),
    ),
  );
  return captured;
}

void main() {
  group('compareAppVersions', () {
    test('compares base versions', () {
      expect(
        UpdateService.compareAppVersions('2.0.19-jester1', '2.0.18-jester9'),
        greaterThan(0),
      );
      expect(
        UpdateService.compareAppVersions('2.0.18-jester5', '2.0.18-jester5'),
        0,
      );
    });

    test('compares jester numbers as numbers', () {
      expect(
        UpdateService.compareAppVersions('2.0.18-jester10', '2.0.18-jester5'),
        greaterThan(0),
      );
      expect(
        UpdateService.compareAppVersions('v2.0.18-jester4', '2.0.18-jester5'),
        lessThan(0),
      );
    });

    test('build suffix does not change order', () {
      expect(
        UpdateService.compareAppVersions(
          '2.0.18-jester5+2224',
          '2.0.18-jester5+2223',
        ),
        0,
      );
    });
  });

  group('parseUpdateRelease', () {
    test('returns newer release with platform file link', () {
      final body = jsonEncode([
        release('v2.0.18-jester4'),
        release(
          'v2.0.18-jester5',
          apk: 'music-jester.apk',
          deb: 'music-jester.deb',
        ),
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

    test('offers jester12 to jester11 users', () {
      final body = jsonEncode([
        release(
          'v2.0.18-jester12',
          apk: 'music-jester-v2.0.18-jester12-arm64-v8a.apk',
        ),
      ]);
      final update = UpdateService.parseUpdateRelease(
        body,
        currentVersion: '2.0.18-jester11',
        android: true,
        linux: false,
      );
      expect(update!.version, '2.0.18-jester12');
      expect(update.downloadUrl, endsWith('arm64-v8a.apk'));
    });

    test('offers jester11 to jester10 users', () {
      final body = jsonEncode([
        release(
          'v2.0.18-jester11',
          apk: 'music-jester-v2.0.18-jester11-arm64-v8a.apk',
        ),
      ]);
      final update = UpdateService.parseUpdateRelease(
        body,
        currentVersion: '2.0.18-jester10',
        android: true,
        linux: false,
      );
      expect(update!.version, '2.0.18-jester11');
      expect(update.downloadUrl, endsWith('arm64-v8a.apk'));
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

  group('checkForUpdate', () {
    test('fetches the GitHub response and caches a newer release', () async {
      final client = MockClient((request) async {
        expect(request.url.toString(), 'https://example.com/releases');
        expect(request.headers['Accept'], 'application/vnd.github+json');
        expect(request.headers['User-Agent'], 'MusicJester');
        return http.Response(
          jsonEncode([
            release(
              'v2.0.18-jester11',
              apk: 'music-jester-v2.0.18-jester11-arm64-v8a.apk',
            ),
          ]),
          200,
        );
      });
      final service = UpdateService(
        client: client,
        releasesUrl: 'https://example.com/releases',
        currentVersion: () async => '2.0.18-jester10',
        android: true,
        linux: false,
      );

      final update = await service.checkForUpdate();

      expect(update!.version, '2.0.18-jester11');
      expect(update.downloadUrl, endsWith('arm64-v8a.apk'));
      expect(service.cachedUpdate, same(update));
    });

    test('returns null when the current version is latest', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode([
            release(
              'v2.0.18-jester10',
              apk: 'music-jester-v2.0.18-jester10-arm64-v8a.apk',
            ),
          ]),
          200,
        ),
      );
      final service = UpdateService(
        client: client,
        currentVersion: () async => '2.0.18-jester10',
        android: true,
        linux: false,
      );

      expect(await service.checkForUpdate(), isNull);
      expect(service.cachedUpdate, isNull);
    });

    test('throws when GitHub returns an error status', () async {
      final client = MockClient((_) async => http.Response('Forbidden', 403));
      final service = UpdateService(
        client: client,
        currentVersion: () async => '2.0.18-jester10',
        android: true,
        linux: false,
      );

      await expectLater(service.checkForUpdate(), throwsA(isA<Exception>()));
    });
  });

  testWidgets('UpdateDialog shows the new version and closes with Later', (
    tester,
  ) async {
    final info = UpdateInfo(
      version: '2.0.18-jester11',
      name: 'Music Jester 2.0.18-jester11',
      body: 'Release notes',
      publishedAt: '2026-12-31T00:00:00Z',
      downloadUrl:
          'https://example.com/music-jester-v2.0.18-jester11-windows-x64-setup.exe',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => UpdateDialog(info),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Update Available'), findsOneWidget);
    expect(find.text('Version 2.0.18-jester11'), findsOneWidget);
    expect(
      find.textContaining('Release notes', findRichText: true),
      findsOneWidget,
    );

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Update Available'), findsNothing);
  });

  testWidgets('autoCheck shows the update dialog for a newer release', (
    tester,
  ) async {
    final service = fakeService(
      jsonEncode([
        release(
          'v2.0.18-jester11',
          apk: 'music-jester-v2.0.18-jester11-arm64-v8a.apk',
        ),
      ]),
    );
    final context = await pumpTestApp(tester);
    final check = service.autoCheck(context);
    await tester.pumpAndSettle();

    expect(find.text('Update Available'), findsOneWidget);
    expect(find.text('Version 2.0.18-jester11'), findsOneWidget);

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    await check;
  });

  testWidgets('manualCheck shows loading then the update dialog', (
    tester,
  ) async {
    final service = UpdateService(
      client: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return http.Response(
          jsonEncode([
            release(
              'v2.0.18-jester11',
              apk: 'music-jester-v2.0.18-jester11-arm64-v8a.apk',
            ),
          ]),
          200,
        );
      }),
      currentVersion: () async => '2.0.18-jester10',
      android: true,
      linux: false,
    );
    final context = await pumpTestApp(tester);
    final check = service.manualCheck(context);
    await tester.pump();

    expect(find.text('Checking for updates…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();
    expect(find.text('Update Available'), findsOneWidget);

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    await check;
  });

  testWidgets('manualCheck shows a connection message on error', (
    tester,
  ) async {
    final service = fakeService('Forbidden', status: 403);
    final context = await pumpTestApp(tester);
    final check = service.manualCheck(context);
    await tester.pumpAndSettle();

    expect(
      find.text('Could not check for updates. Check your connection.'),
      findsOneWidget,
    );
    await check;
  });

  testWidgets(
    'manualCheck keeps the page when the loading dialog closes early',
    (tester) async {
      final service = UpdateService(
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return http.Response(
            jsonEncode([
              release(
                'v2.0.18-jester11',
                apk: 'music-jester-v2.0.18-jester11-arm64-v8a.apk',
              ),
            ]),
            200,
          );
        }),
        currentVersion: () async => '2.0.18-jester10',
        android: true,
        linux: false,
      );
      late BuildContext pageContext;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        body: Builder(
                          builder: (innerContext) {
                            pageContext = innerContext;
                            return TextButton(
                              onPressed: () =>
                                  service.manualCheck(innerContext),
                              child: const Text('Check updates'),
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('Open about'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open about'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check updates'));
      await tester.pump();
      expect(find.text('Checking for updates…'), findsOneWidget);

      // The system back button closes the loading dialog before the check ends.
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Checking for updates…'), findsNothing);
      expect(find.text('Check updates'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 60));
      await tester.pumpAndSettle();
      expect(find.text('Check updates'), findsOneWidget);
      expect(pageContext.mounted, true);
      expect(find.text('Update Available'), findsOneWidget);
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(pageContext.mounted, true);
    },
  );
}
