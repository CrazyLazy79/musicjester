import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/playback_session_store.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-session-store');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('cleans old server logins from the playback box on load', () async {
    final box = await Hive.openBox('PLAYBACK_STATE');
    await box.put('session', {
      'songs': [
        {
          'videoId': 'remote:subsonic:s1',
          'remote': true,
          'remoteId': 's1',
          'title': 'Server song',
          'streamUrl':
              'https://music.test/rest/stream.view?u=lester&t=secret-token&s=salt&id=s1',
          'thumbnails': [
            {
              'url':
                  'https://music.test/rest/getCoverArt.view?u=lester&t=secret-token&s=salt&id=c1',
            },
          ],
        },
      ],
      'index': 0,
      'positionMs': 0,
    });
    await box.close();

    final file = File('${tempDir.path}/playback_state.hive');
    expect(file.existsSync(), true);
    expect(
      latin1.decode(file.readAsBytesSync()).contains('secret-token'),
      true,
    );

    final store = PlaybackSessionStore();
    final sessions = await store.load();

    expect(sessions, hasLength(1));
    final song = sessions.single.songs.single;
    expect(song.containsKey('streamUrl'), false);
    expect(jsonEncode(song), isNot(contains('secret-token')));
    expect(jsonEncode(song), isNot(contains('lester')));
    expect(store.box!.containsKey('session'), false);

    // Compaction removes the old record bytes from the file.
    await store.box!.close();
    final raw = latin1.decode(file.readAsBytesSync());
    expect(raw.contains('secret-token'), false);
    expect(raw.contains('lester'), false);
  });
}
