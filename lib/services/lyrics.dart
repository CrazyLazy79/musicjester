import 'dart:convert';
import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:translator/translator.dart';
import 'package:language_detector/language_detector.dart';
import 'package:gyawun/services/network_status.dart';

class Lyrics {
  Lyrics({
    Directory? cacheDirectory,
    this.maxCacheFiles = defaultMaxCacheFiles,
  }) : assert(maxCacheFiles > 0),
       _cacheDirectory = cacheDirectory;

  static const int defaultMaxCacheFiles = 200;

  final Directory? _cacheDirectory;
  final int maxCacheFiles;
  Map lyricsList = {};

  String _memoryKey(String videoId, String? translation) =>
      '$videoId|${translation ?? ''}';

  Future<File?> _cacheFile(String videoId, String? translation) async {
    try {
      Directory dir;
      final custom = _cacheDirectory;
      if (custom != null) {
        dir = custom;
      } else {
        final base = await getApplicationSupportDirectory();
        dir = Directory(p.join(base.path, 'lyrics_cache'));
      }
      await dir.create(recursive: true);
      final key = base64Url.encode(
        utf8.encode(_memoryKey(videoId, translation)),
      );
      return File(p.join(dir.path, '$key.json'));
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> _readCache(
    String videoId,
    String? translation,
  ) async {
    try {
      final file = await _cacheFile(videoId, translation);
      if (file == null || !await file.exists()) return null;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) return null;
      final data = Map<String, dynamic>.from(decoded);
      if (data['syncedLyrics'] == null && data['plainLyrics'] == null) {
        return null;
      }
      await _pruneCache(file.parent, keep: file);
      return {
        'syncedLyrics': data['syncedLyrics']?.toString(),
        'plainLyrics': data['plainLyrics']?.toString(),
        'transLyrics': data['transLyrics']?.toString() ?? '',
      };
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(
    String videoId,
    String? translation,
    Map<String, dynamic> data,
  ) async {
    try {
      final file = await _cacheFile(videoId, translation);
      if (file == null) return;
      await file.writeAsString(jsonEncode(data), flush: true);
      await _pruneCache(file.parent, keep: file);
    } catch (_) {
      // A failed cache write must not stop the lyrics from showing.
    }
  }

  static final RegExp _cacheFileName = RegExp(
    r'^[A-Za-z0-9_=-]+\.json$',
  );

  Future<void> _pruneCache(Directory dir, {required File keep}) async {
    try {
      final files = <File>[];
      await for (final entity in dir.list()) {
        if (entity is File && _cacheFileName.hasMatch(p.basename(entity.path))) {
          files.add(entity);
        }
      }
      var excess = files.length - maxCacheFiles;
      if (excess <= 0) return;
      final candidates = files
          .where((file) => file.path != keep.path)
          .toList();
      final modified = <String, DateTime>{};
      for (final file in candidates) {
        try {
          modified[file.path] = (await file.stat()).modified;
        } catch (_) {
          modified[file.path] = DateTime.fromMillisecondsSinceEpoch(0);
        }
      }
      candidates.sort(
        (a, b) => modified[a.path]!.compareTo(modified[b.path]!),
      );
      for (final file in candidates) {
        if (excess <= 0) break;
        try {
          await file.delete();
          excess--;
        } catch (_) {}
      }
    } catch (_) {
      // Cache cleanup is optional and must not stop lyrics from showing.
    }
  }

  Future<Map<String, dynamic>> getLyrics({
    required String videoId,
    required String title,
    required int durationInSeconds,
    String? artist,
    String? album,
    String? translation,
  }) async {
    final memoryKey = _memoryKey(videoId, translation);
    final remembered = lyricsList[memoryKey];
    if (remembered is Map) return Map<String, dynamic>.from(remembered);

    final cached = await _readCache(videoId, translation);
    if (cached != null) {
      lyricsList[memoryKey] = cached;
      return cached;
    }

    // When translated lyrics are requested, use saved base lyrics before
    // trying the network. A dead connection must not block the screen for 20s.
    Map<String, dynamic>? baseLyrics;
    if (translation != null) {
      baseLyrics = await _readCache(videoId, null);
    }
    if (baseLyrics == null) {
      Map response = {};
      try {
        response = await fetchLyrics(
          videoId: videoId,
          title: title,
          durationInSeconds: durationInSeconds,
          album: album,
          artist: artist,
        );
      } catch (_) {
        response = {};
      }
      if (response["syncedLyrics"] != null || response['plainLyrics'] != null) {
        baseLyrics = {
          "syncedLyrics": response["syncedLyrics"]?.toString(),
          "plainLyrics": response['plainLyrics']?.toString(),
          "transLyrics": "",
        };
        await _writeCache(videoId, null, baseLyrics);
      }
    }

    if (baseLyrics != null) {
      if (translation == null) {
        lyricsList[memoryKey] = baseLyrics;
        return baseLyrics;
      }
      final result = await _translateLyrics(baseLyrics, translation);
      if (result.translated) {
        await _writeCache(videoId, translation, result.data);
        lyricsList[memoryKey] = result.data;
        return result.data;
      }
      // Do not cache a failed translation. Return the original text so the
      // user still sees lyrics, and try the translation again later.
      return result.data;
    }

    final offline = await NetworkStatus.isOffline();
    return offline ? {'success': false, 'offline': true} : {'success': false};
  }

  Future<String?> detectLyricsLanguage(String content) async {
    try {
      return await LanguageDetector.getLanguageCode(content: content);
    } catch (_) {
      return null;
    }
  }

  Future<({Map<String, dynamic> data, bool translated})> _translateLyrics(
    Map<String, dynamic> base,
    String translation,
  ) async {
    final data = Map<String, dynamic>.from(base);
    final content = base['plainLyrics'] ?? base['syncedLyrics'];
    if (content == null) {
      return (data: data, translated: false);
    }
    final lyricsLang = await detectLyricsLanguage(content.toString());
    if (lyricsLang == null || lyricsLang == translation) {
      return (data: data, translated: false);
    }
    if (base['syncedLyrics'] != null) {
      final transLyrics =
          await translateSyncLyrics(
            base['syncedLyrics'].toString(),
            lyricsLang,
            translation,
          ) ??
          '';
      if (transLyrics.trim().isEmpty) {
        return (data: data, translated: false);
      }
      data['transLyrics'] = transLyrics;
      return (data: data, translated: true);
    }
    final transPlain =
        await translatePlainLyrics(
          base['plainLyrics'].toString(),
          lyricsLang,
          translation,
        ) ??
        '';
    if (transPlain.trim().isEmpty) {
      return (data: data, translated: false);
    }
    data['plainLyrics'] = transPlain;
    return (data: data, translated: true);
  }

  void fixLrcFormat(Map lrc) {
    final synced = lrc['syncedLyrics'];
    if (synced is String) {
      lrc['syncedLyrics'] = synced.replaceAllMapped(
        RegExp(r'\[(\d{2}):(\d{2}):(\d{2,3})\]'),
        (match) {
          return '[${match.group(1)}:${match.group(2)}.${match.group(3)}]';
        },
      );
    }
  }

  Future<Map> fetchLyrics({
    required String videoId,
    required String title,
    required int durationInSeconds,
    String? artist,
    String? album,
  }) async {
    try {
      Uri uri;
      bool isSpecificSearch = false;
      if (artist != null && album != null) {
        uri = Uri.https('lrclib.net', '/api/get', {
          'artist_name': artist,
          'track_name': title,
          'album_name': album,
          'duration': durationInSeconds.toString(),
        });
        isSpecificSearch = true;
      } else {
        final params = {'track_name': title};
        if (artist != null) params['artist_name'] = artist;
        if (album != null) params['album_name'] = album;
        uri = Uri.https('lrclib.net', '/api/search', params);
      }
      final response = await get(uri).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        debugPrint("Error in lrclib get : ${response.statusCode}");
        return {};
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      Map lyric = {};
      if (isSpecificSearch) {
        if (decoded is Map) lyric = decoded;
      } else {
            if (decoded is List && decoded.isNotEmpty) {
          lyric = selectBestLyricsResult(decoded, durationInSeconds);
        }
      }
      fixLrcFormat(lyric);
      return lyric;
    } catch (e) {
      debugPrint("Error in fetchLyrics: $e");
      return {};
    }
  }

  /// Picks the result whose duration is closest to [durationInSeconds].
  /// Entries without a valid numeric duration sort after valid entries.
  static Map selectBestLyricsResult(List results, int durationInSeconds) {
    final candidates = results.whereType<Map>().toList();
    if (candidates.isEmpty) return {};
    double? durationOf(Map item) {
      final value = item['duration'];
      return value is num && value.isFinite ? value.toDouble() : null;
    }

    final target = durationInSeconds.toDouble();
    candidates.sort((a, b) {
      final durA = durationOf(a);
      final durB = durationOf(b);
      if (durA == null && durB == null) return 0;
      if (durA == null) return 1;
      if (durB == null) return -1;
      return (durA - target).abs().compareTo((durB - target).abs());
    });
    return candidates.first;
  }

  Future<String?> translateSyncLyrics(
    String lyric,
    String from,
    String to,
  ) async {
    try {
      Translation trans = await lyric.translate(from: from, to: to);
      final transLines = trans.text.split("\n");
      final lyricLines = lyric.split("\n");
      if (lyricLines.length != transLines.length) {
        throw Exception("Translation lines do not match original lines");
      }
      String transLyric = "";
      for (int i = 0; i < transLines.length; i++) {
        transLyric +=
            "${lyricLines[i].split("]")[0]}]${transLines[i].split("]")[1]}\n";
      }
      return transLyric;
    } catch (e) {
      return "";
    }
  }

  Future<String?> translatePlainLyrics(
    String lyric,
    String from,
    String to,
  ) async {
    try {
      Translation trans = await lyric.translate(from: from, to: to);
      final lines = lyric.split("\n");
      final transLines = trans.text.split("\n");
      if (lines.length != transLines.length) {
        throw Exception("Translation lines do not match original lines");
      }
      String transLyric = '';
      for (int i = 0; i < lines.length; i++) {
        transLyric += "${lines[i]}\n[${transLines[i]}]\n\n";
      }
      return transLyric;
    } catch (e) {
      return "";
    }
  }
}
