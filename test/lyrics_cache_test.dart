import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/lyrics.dart';
import 'package:gyawun/services/network_status.dart';

class _FakeLyrics extends Lyrics {
  _FakeLyrics({
    super.cacheDirectory,
    super.maxCacheFiles,
    this.response = const {},
    this.fail = false,
  });

  final Map response;
  final bool fail;
  int fetchCalls = 0;

  @override
  Future<Map> fetchLyrics({
    required String videoId,
    required String title,
    required int durationInSeconds,
    String? artist,
    String? album,
  }) async {
    fetchCalls++;
    if (fail) throw Exception('offline');
    return response;
  }
}

void main() {
  late Directory cacheDir;

  setUp(() async {
    cacheDir = await Directory.systemTemp.createTemp('mj-lyrics-cache-test');
  });

  tearDown(() async {
    NetworkStatus.debugCheck = null;
    if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
  });

  const response = {
    'syncedLyrics': '[00:00.00]First line\n[00:05.00]Second line',
    'plainLyrics': 'First line\nSecond line',
  };

  Future<Map<String, dynamic>> load(Lyrics lyrics, {String id = 'song-1'}) {
    return lyrics.getLyrics(
      videoId: id,
      title: 'Test Song',
      artist: 'Test Artist',
      durationInSeconds: 180,
    );
  }

  test('saves fetched lyrics on disk and reads them without the network', () async {
    final online = _FakeLyrics(cacheDirectory: cacheDir, response: response);
    final first = await load(online);
    expect(online.fetchCalls, 1);
    expect(first['syncedLyrics'], response['syncedLyrics']);
    expect(
      cacheDir.listSync().whereType<File>(),
      isNotEmpty,
    );

    // A new instance has no memory cache. The network fetch fails.
    final offline = _FakeLyrics(
      cacheDirectory: cacheDir,
      fail: true,
    );
    final cached = await load(offline);
    expect(offline.fetchCalls, 0);
    expect(cached['syncedLyrics'], response['syncedLyrics']);
    expect(cached['plainLyrics'], response['plainLyrics']);
  });

  test('caches song IDs with colons, such as local and remote songs', () async {
    final online = _FakeLyrics(cacheDirectory: cacheDir, response: response);
    await load(online, id: 'remote:jellyfin:trk-1');

    final offline = _FakeLyrics(cacheDirectory: cacheDir, fail: true);
    final cached = await load(offline, id: 'remote:jellyfin:trk-1');
    expect(offline.fetchCalls, 0);
    expect(cached['syncedLyrics'], response['syncedLyrics']);
  });

  test('ignores a broken cache file and fetches the lyrics again', () async {
    final online = _FakeLyrics(cacheDirectory: cacheDir, response: response);
    await load(online);
    for (final file in cacheDir.listSync().whereType<File>()) {
      await file.writeAsString('not json');
    }

    final second = _FakeLyrics(cacheDirectory: cacheDir, response: response);
    final data = await load(second);
    expect(second.fetchCalls, 1);
    expect(data['syncedLyrics'], response['syncedLyrics']);
  });

  test('reports offline when no lyrics are saved', () async {
    NetworkStatus.debugCheck = () async => [ConnectivityResult.none];
    final offline = _FakeLyrics(cacheDirectory: cacheDir, fail: true);
    final data = await load(offline);
    expect(offline.fetchCalls, 1);
    expect(data['success'], isFalse);
    expect(data['offline'], isTrue);
  });

  test('ignores bad or missing duration values when it picks lyrics', () {
    final picked = Lyrics.selectBestLyricsResult([
      {'duration': 'unknown', 'plainLyrics': 'bad duration'},
      'not a map',
      {'duration': 200, 'plainLyrics': 'far'},
      {'duration': 181, 'plainLyrics': 'near'},
    ], 180);
    expect(picked['plainLyrics'], 'near');

    final allBad = Lyrics.selectBestLyricsResult([
      {'duration': null, 'plainLyrics': 'first'},
      {'duration': double.nan, 'plainLyrics': 'second'},
    ], 180);
    expect(allBad['plainLyrics'], 'first');
  });

  test('keeps the saved lyrics cache below its file limit', () async {
    final writer = _FakeLyrics(
      cacheDirectory: cacheDir,
      maxCacheFiles: 2,
      response: response,
    );
    for (final id in ['one', 'two', 'three']) {
      await load(writer, id: id);
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    final files = cacheDir.listSync().whereType<File>().toList();
    expect(files.length, lessThanOrEqualTo(2));

    final reader = _FakeLyrics(cacheDirectory: cacheDir, fail: true);
    final cached = await load(reader, id: 'three');
    expect(reader.fetchCalls, 0);
    expect(cached['syncedLyrics'], response['syncedLyrics']);
  });
}
