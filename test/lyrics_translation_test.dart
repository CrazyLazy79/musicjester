import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/lyrics.dart';

class _TranslationLyrics extends Lyrics {
  _TranslationLyrics({
    super.cacheDirectory,
    this.response = const {},
    this.detectedLanguage = 'en',
    this.plainResult = '',
    this.syncResult = '',
  });

  final Map response;
  final String? detectedLanguage;
  String plainResult;
  String syncResult;
  int fetchCalls = 0;
  int plainCalls = 0;
  int syncCalls = 0;

  @override
  Future<Map> fetchLyrics({
    required String videoId,
    required String title,
    required int durationInSeconds,
    String? artist,
    String? album,
  }) async {
    fetchCalls++;
    return response;
  }

  @override
  Future<String?> detectLyricsLanguage(String content) async =>
      detectedLanguage;

  @override
  Future<String?> translatePlainLyrics(
    String lyric,
    String from,
    String to,
  ) async {
    plainCalls++;
    return plainResult;
  }

  @override
  Future<String?> translateSyncLyrics(
    String lyric,
    String from,
    String to,
  ) async {
    syncCalls++;
    return syncResult;
  }
}

void main() {
  late Directory cacheDir;

  setUp(() async {
    cacheDir = await Directory.systemTemp.createTemp('mj-lyrics-translation');
  });

  tearDown(() async {
    if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
  });

  Future<Map<String, dynamic>> load(
    Lyrics lyrics, {
    String? translation = 'hi',
  }) {
    return lyrics.getLyrics(
      videoId: 'song-1',
      title: 'Test song',
      artist: 'Test artist',
      durationInSeconds: 180,
      translation: translation,
    );
  }

  test(
    'failed plain translation keeps base lyrics and is not cached',
    () async {
      const base = {'plainLyrics': 'First line\nSecond line'};
      final first = _TranslationLyrics(
        cacheDirectory: cacheDir,
        response: base,
        plainResult: '',
      );

      final data = await load(first);
      expect(first.fetchCalls, 1);
      expect(first.plainCalls, 1);
      expect(data['plainLyrics'], base['plainLyrics']);
      expect(data['transLyrics'], '');
      expect(cacheDir.listSync().whereType<File>(), hasLength(1));

      final retry = _TranslationLyrics(
        cacheDirectory: cacheDir,
        response: const {},
        plainResult: 'First line\n[Pehli line]\n',
      );
      final translated = await load(retry);
      expect(
        retry.fetchCalls,
        0,
        reason: 'base cache must not hit the network',
      );
      expect(retry.plainCalls, 1, reason: 'failed translation must be retried');
      expect(translated['plainLyrics'], 'First line\n[Pehli line]\n');
      expect(cacheDir.listSync().whereType<File>(), hasLength(2));
    },
  );

  test('failed synced translation is not cached and uses base cache', () async {
    const synced = {'syncedLyrics': '[00:00.00]First line'};
    final first = _TranslationLyrics(
      cacheDirectory: cacheDir,
      response: synced,
      syncResult: '',
    );

    final data = await load(first);
    expect(first.fetchCalls, 1);
    expect(first.syncCalls, 1);
    expect(data['transLyrics'], '');
    expect(data['syncedLyrics'], synced['syncedLyrics']);
    expect(cacheDir.listSync().whereType<File>(), hasLength(1));

    final retry = _TranslationLyrics(
      cacheDirectory: cacheDir,
      response: const {},
      syncResult: '[00:00.00]Pehli line',
    );
    final translated = await load(retry);
    expect(retry.fetchCalls, 0);
    expect(retry.syncCalls, 1);
    expect(translated['transLyrics'], '[00:00.00]Pehli line');
    expect(cacheDir.listSync().whereType<File>(), hasLength(2));
  });

  test(
    'same language does not cache a translation or call fetch again',
    () async {
      const base = {'plainLyrics': 'First line'};
      final first = _TranslationLyrics(
        cacheDirectory: cacheDir,
        response: base,
        detectedLanguage: 'en',
      );
      await load(first, translation: null);

      final same = _TranslationLyrics(
        cacheDirectory: cacheDir,
        response: const {},
        detectedLanguage: 'en',
      );
      final data = await load(same, translation: 'en');
      expect(same.fetchCalls, 0);
      expect(same.plainCalls, 0);
      expect(data['plainLyrics'], base['plainLyrics']);
    },
  );
}
