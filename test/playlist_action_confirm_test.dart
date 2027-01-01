import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/services/library.dart';
import 'package:gyawun/utils/bottom_modals.dart';
import 'package:provider/provider.dart';

class _FakeLibraryService extends ChangeNotifier implements LibraryService {
  int cleared = 0;

  @override
  Future<String> clearPlaylist(String playlistId) async {
    cleared++;
    return 'Playlist cleared';
  }

  @override
  Map? getPlaylist(String key) => {'playlistId': key, 'title': 'Test playlist'};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await GetIt.I.reset();
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  testWidgets('confirmed Clear playlist action runs after confirm', (
    tester,
  ) async {
    final library = _FakeLibraryService();
    final playlist = <String, dynamic>{
      'playlistId': 'playlist-1',
      'title': 'Test playlist',
      'isPredefined': false,
      'iconId': 'musicNoteList',
    };

    await tester.pumpWidget(
      ChangeNotifierProvider<LibraryService>.value(
        value: library,
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: S.delegate.supportedLocales,
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Modals.showPlaylistBottomModal(context, playlist);
                  },
                  child: const Text('Open playlist'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open playlist'));
    await tester.pumpAndSettle();
    expect(find.text('Clear playlist'), findsOneWidget);

    await tester.tap(find.text('Clear playlist'));
    await tester.pumpAndSettle();
    expect(find.text('Remove all songs from this playlist?'), findsOneWidget);

    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();

    expect(library.cleared, 1);
    expect(tester.takeException(), isNull);

    // Let the toast timer finish so the test leaves no pending timers.
    await tester.pump(const Duration(seconds: 3));
  });
}
