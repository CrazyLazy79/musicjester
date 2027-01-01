import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/core/widgets/song_tile.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/utils/song_thumbnail.dart';

class _FakeDownloadManager implements DownloadManager {
  @override
  Map? getDownload(String songId) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await GetIt.I.reset();
    GetIt.I.registerSingleton<DownloadManager>(_FakeDownloadManager());
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  Future<Size> pumpTile(WidgetTester tester, Object? aspectRatio) async {
    final song = <String, dynamic>{
      'videoId': 'song-1',
      'title': 'Test Song',
      'subtitle': 'Test Artist',
    };
    if (aspectRatio != null) song['aspectRatio'] = aspectRatio;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SongTile(song: song)),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    return tester.getSize(find.byType(SongThumbnail));
  }

  testWidgets('invalid aspect ratios use a square cover', (tester) async {
    for (final bad in <Object?>['wide', 0, -4, double.infinity, double.nan]) {
      final size = await pumpTile(tester, bad);
      expect(size, const Size(50, 50), reason: 'aspectRatio=$bad');
    }
  });

  testWidgets('a valid aspect ratio keeps its cover height', (tester) async {
    final size = await pumpTile(tester, 4);
    expect(size, const Size(50, 12.5));
  });
}
