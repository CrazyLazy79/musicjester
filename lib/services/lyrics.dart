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
  Lyrics({Directory? cacheDirectory}) : _cacheDirectory = cacheDirectory;

  final Directory? _cacheDirectory;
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
    } catch (_) {
      // A failed cache write must not stop the lyrics from showing.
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
      final Map<String, dynamic> baseLyrics = {
        "syncedLyrics": response["syncedLyrics"]?.toString(),
        "plainLyrics": response["plainLyrics"]?.toString(),
        "transLyrics": "",
      };
      await _writeCache(videoId, null, baseLyrics);
      final Map<String, dynamic> lyricsData = Map.from(baseLyrics);
      if (translation != null) {
        String? lyricsLang;
        try {
          lyricsLang = await LanguageDetector.getLanguageCode(
            content: response["plainLyrics"] ?? response["syncedLyrics"],
          );
        } catch (_) {
          lyricsLang = null;
        }
        if (lyricsLang != null && lyricsLang != translation) {
          if (response["syncedLyrics"] != null) {
            lyricsData["transLyrics"] =
                await translateSyncLyrics(
                  response["syncedLyrics"].toString(),
                  lyricsLang,
                  translation,
                ) ??
                "";
          } else {
            lyricsData["plainLyrics"] = await translatePlainLyrics(
              response['plainLyrics'],
              lyricsLang,
              translation,
            );
          }
        }
        await _writeCache(videoId, translation, lyricsData);
      }
      lyricsList[memoryKey] = lyricsData;
      return lyricsData;
    }

    // The fetch failed. A saved base translation still works offline.
    if (translation != null) {
      final base = await _readCache(videoId, null);
      if (base != null) {
        lyricsList[memoryKey] = base;
        return base;
      }
    }
    final offline = await NetworkStatus.isOffline();
    return offline ? {'success': false, 'offline': true} : {'success': false};
  }

  void fixLrcFormat(Map lrc) {
    if (lrc.containsKey('syncedLyrics') && lrc['syncedLyrics'] != null) {
      lrc['syncedLyrics'] = (lrc['syncedLyrics'] as String)
          .replaceAllMapped(RegExp(r'\[(\d{2}):(\d{2}):(\d{2,3})\]'), (match) {
        return '[${match.group(1)}:${match.group(2)}.${match.group(3)}]';
      });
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
          decoded.sort((a, b) {
            final durA = (a['duration'] as num).toDouble();
            final durB = (b['duration'] as num).toDouble();
            final target = durationInSeconds.toDouble();
            return (durA - target).abs().compareTo((durB - target).abs());
          });
          lyric = decoded.first;
        }
      }
      fixLrcFormat(lyric);
      return lyric;
    } catch (e) {
      debugPrint("Error in fetchLyrics: $e");
      return {};
    }
  }

  Future<String?> translateSyncLyrics(
      String lyric, String from, String to) async {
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
      String lyric, String from, String to) async {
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
