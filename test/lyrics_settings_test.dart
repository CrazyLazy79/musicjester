import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-lyrics-settings');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('keeps a separate lyrics offset for each song', () async {
    final settings = await SettingsManager.create();
    expect(settings.lyricsOffsetFor('song-a'), 0);

    settings.setLyricsOffset('song-a', 1000);
    settings.setLyricsOffset('song-b', -500);
    expect(settings.lyricsOffsetFor('song-a'), 1000);
    expect(settings.lyricsOffsetFor('song-b'), -500);
    expect(settings.lyricsOffsetFor('song-c'), 0);

    // Reset one song. The other song keeps its value.
    settings.setLyricsOffset('song-a', 0);
    expect(settings.lyricsOffsetFor('song-a'), 0);
    expect(settings.lyricsOffsetFor('song-b'), -500);
    expect(settings.lyricsOffsets.containsKey('song-a'), isFalse);
  });

  test('saves per-song offsets and loads them after a restart', () async {
    final settings = await SettingsManager.create();
    settings.setLyricsOffset('song-a', 1500);
    settings.setLyricsOffset('remote:jellyfin:trk-1', -1000);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    await Hive.close();
    Hive.init(tempDir.path);
    final restarted = await SettingsManager.create();
    expect(restarted.lyricsOffsetFor('song-a'), 1500);
    expect(restarted.lyricsOffsetFor('remote:jellyfin:trk-1'), -1000);
    expect(restarted.lyricsOffsetFor('song-b'), 0);
  });
}
