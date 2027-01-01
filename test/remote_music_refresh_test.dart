import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/screens/library/remote/remote_music_page.dart';
import 'package:gyawun/services/remote_music_service.dart';

class _FakeRemoteMusicService extends ChangeNotifier
    implements RemoteMusicService {
  final List<int> albumCalls = [];
  final Map<int, List<Completer<RemoteAlbumPageResult>>> pending = {};

  @override
  bool get isLoggedIn => true;

  @override
  String? get serverUrl => 'https://music.test';

  @override
  String? get username => 'listener';

  @override
  String get serverName => 'Jellyfin';

  @override
  String? get serverHost => 'music.test';

  @override
  Future<RemoteAlbumPageResult> fetchAlbumsPage({
    int offset = 0,
    int limit = 50,
  }) {
    albumCalls.add(offset);
    final completer = Completer<RemoteAlbumPageResult>();
    pending.putIfAbsent(offset, () => []).add(completer);
    return completer.future;
  }

  void complete(int callIndex, RemoteAlbumPageResult result) {
    final offset = albumCalls[callIndex];
    pending[offset]!.removeAt(0).complete(result);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeRemoteMusicService service;

  setUp(() async {
    await GetIt.I.reset();
    service = _FakeRemoteMusicService();
    GetIt.I.registerSingleton<RemoteMusicService>(service);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  Widget app() {
    return MaterialApp(
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      theme: ThemeData.dark(useMaterial3: true),
      home: const RemoteMusicPage(),
    );
  }

  testWidgets('Refresh during Load more allows loading more again', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pump();

    service.complete(
      0,
      const RemoteAlbumPageResult(
        albums: [RemoteAlbum(id: 'a1', name: 'Album One')],
        hasMore: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Load more'), findsOneWidget);

    await tester.tap(find.text('Load more'));
    await tester.pump();
    expect(find.text('Load more'), findsNothing);

    await tester.tap(find.byTooltip('Refresh'));
    await tester.pump();
    service.complete(
      2,
      const RemoteAlbumPageResult(
        albums: [RemoteAlbum(id: 'a1', name: 'Album One')],
        hasMore: true,
      ),
    );
    await tester.pumpAndSettle();

    // Complete the stale load-more request from before the refresh.
    service.complete(
      1,
      const RemoteAlbumPageResult(
        albums: [RemoteAlbum(id: 'a2', name: 'Album Two')],
        hasMore: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Load more'), findsOneWidget);
    expect(find.text('Album Two'), findsNothing);

    await tester.tap(find.text('Load more'));
    await tester.pump();
    expect(service.albumCalls, [0, 1, 0, 1]);
  });
}
