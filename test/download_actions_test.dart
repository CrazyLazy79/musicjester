import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/utils/download_actions.dart';

class _FakeDownloadManager implements DownloadManager {
  DownloadPlaylistResult result = const DownloadPlaylistResult(
    started: 0,
    skipped: [],
  );
  Map? lastPlaylist;
  Object? error;

  @override
  Future<DownloadPlaylistResult> downloadPlaylist(Map playlist) async {
    lastPlaylist = playlist;
    if (error != null) throw error!;
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _app() {
  return MaterialApp(
    localizationsDelegates: const [
      S.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: S.delegate.supportedLocales,
    home: Builder(
      builder: (context) => Scaffold(
        body: ElevatedButton(
          key: const ValueKey('open'),
          onPressed: () {
            showModalBottomSheet<void>(
              context: context,
              builder: (sheetContext) => TextButton(
                key: const ValueKey('start-playlist'),
                onPressed: () {
                  unawaited(
                    DownloadActions.startPlaylist(sheetContext, {
                      'playlistId': 'PL-1',
                      'title': 'Road Trip',
                      'isPredefined': false,
                      'songs': const [],
                    }),
                  );
                },
                child: const Text('Start'),
              ),
            );
          },
          child: const Text('Open'),
        ),
      ),
    ),
  );
}

Future<void> _openAndStartPlaylist(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('open')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('start-playlist')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _finishSnackBar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpAndSettle();
}

void main() {
  late _FakeDownloadManager manager;

  setUp(() async {
    await GetIt.I.reset();
    manager = _FakeDownloadManager();
    GetIt.I.registerSingleton<DownloadManager>(manager);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  testWidgets('playlist download shows one message with the skipped path', (
    tester,
  ) async {
    manager.result = const DownloadPlaylistResult(
      started: 0,
      skipped: [
        DownloadDuplicate(
          kind: DownloadDuplicateKind.localFiles,
          path: '/music/Local Song.mp3',
        ),
      ],
    );

    await tester.pumpWidget(_app());
    await _openAndStartPlaylist(tester);

    expect(manager.lastPlaylist?['playlistId'], 'PL-1');
    expect(find.byKey(const ValueKey('start-playlist')), findsNothing);
    expect(
      find.textContaining('Already in Local files: /music/Local Song.mp3'),
      findsOneWidget,
    );
    expect(find.text('Download started...'), findsNothing);
    await _finishSnackBar(tester);
  });

  testWidgets('playlist download shows only the started message', (
    tester,
  ) async {
    manager.result = const DownloadPlaylistResult(started: 2, skipped: []);

    await tester.pumpWidget(_app());
    await _openAndStartPlaylist(tester);

    expect(find.text('Download started...'), findsOneWidget);
    expect(find.textContaining('Already in'), findsNothing);
    await _finishSnackBar(tester);
  });

  testWidgets('playlist download shows started and skipped counts together', (
    tester,
  ) async {
    manager.result = const DownloadPlaylistResult(
      started: 1,
      skipped: [
        DownloadDuplicate(
          kind: DownloadDuplicateKind.downloads,
          path: '/music/Blue Moon.m4a',
        ),
      ],
    );

    await tester.pumpWidget(_app());
    await _openAndStartPlaylist(tester);

    expect(
      find.textContaining(
        'Download started. Already in Downloads or Local files: 1',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('Already in Downloads: /music/Blue Moon.m4a'),
      findsOneWidget,
    );
    await _finishSnackBar(tester);
  });

  testWidgets('playlist download shows a failure message when loading fails', (
    tester,
  ) async {
    manager.error = Exception('offline');

    await tester.pumpWidget(_app());
    await _openAndStartPlaylist(tester);

    expect(find.text('Download failed.'), findsOneWidget);
    expect(find.byKey(const ValueKey('start-playlist')), findsNothing);
    await _finishSnackBar(tester);
  });

  testWidgets('empty playlist download shows that no songs were found', (
    tester,
  ) async {
    manager.result = const DownloadPlaylistResult(started: 0, skipped: []);

    await tester.pumpWidget(_app());
    await _openAndStartPlaylist(tester);

    expect(find.text('No songs found.'), findsOneWidget);
    await _finishSnackBar(tester);
  });
}
