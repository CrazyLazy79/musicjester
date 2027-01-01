import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:gyawun/services/settings_manager.dart';

class HistoryManager {
  final SearchHistory searches;
  final SongHistory songs;

  HistoryManager._(this.searches, this.songs);

  static Future<HistoryManager> create() async {
    final searches = await SearchHistory.create();
    final songs = await SongHistory.create();
    final instance = HistoryManager._(searches, songs);
    return instance;
  }
}

class SearchHistory {
  final Box _box;

  SearchHistory._(this._box);

  static Future<SearchHistory> create() async {
    final boxName = 'SEARCH_HISTORY';
    await Hive.openBox(boxName);
    final instance = SearchHistory._(Hive.box(boxName));
    return instance;
  }

  Map get all => _box.toMap();

  /// Oldest first. The search screen reverses this list to show newest first.
  List<Map<String, dynamic>> getList({String? filter}) {
    final entries = <({String query, int updatedAt, String key})>[];
    // Old entries have no time. Give them increasing times in box order so
    // they keep their real order instead of sorting by their key text.
    var legacyTime = 0;
    for (final entry in _box.toMap().entries) {
      final raw = entry.value;
      String? query;
      int? updatedAt;
      if (raw is String) {
        query = raw;
      } else if (raw is Map) {
        final value = raw['query'];
        if (value is String) query = value;
        final stamp = raw['updatedAt'];
        if (stamp is num && stamp.isFinite && stamp > 0) {
          final whole = stamp.toInt();
          if (whole > 0) updatedAt = whole;
        }
      }
      if (query == null || query.trim().isEmpty) continue;
      if (filter != null &&
          !query.toLowerCase().contains(filter.toLowerCase())) {
        continue;
      }
      entries.add((
        query: query,
        updatedAt: updatedAt ?? legacyTime++,
        key: entry.key.toString(),
      ));
    }
    entries.sort((a, b) {
      final byTime = a.updatedAt.compareTo(b.updatedAt);
      return byTime != 0 ? byTime : a.key.compareTo(b.key);
    });
    return entries
        .map(
          (entry) => {'type': 'TEXT', 'query': entry.query, 'isHistory': true},
        )
        .toList();
  }

  int _nextTimestamp() {
    final now = DateTime.now().millisecondsSinceEpoch;
    var latest = 0;
    for (final raw in _box.values) {
      if (raw is Map) {
        final stamp = raw['updatedAt'];
        if (stamp is num && stamp.isFinite) {
          final value = stamp.toInt();
          if (value > latest) latest = value;
        }
      }
    }
    return now > latest ? now : latest + 1;
  }

  Future<void> add(String value) async {
    if (GetIt.I<SettingsManager>().searchHistory) {
      final key = value.toLowerCase();
      final stamp = _nextTimestamp();
      await _box.delete(key);
      await _box.put(key, {'query': value, 'updatedAt': stamp});
    }
  }

  Future<void> clear() async {
    await _box.clear();
  }
}

class SongHistory {
  final Box _box;

  SongHistory._(this._box);

  static Future<SongHistory> create() async {
    final boxName = 'SONG_HISTORY';
    await Hive.openBox(boxName);
    final instance = SongHistory._(Hive.box(boxName));
    return instance;
  }

  Listenable get listenable => _box.listenable();
  int get count => _box.length;
  Map get all => _box.toMap();

  static int _safeInt(Object? value) {
    if (value is! num || !value.isFinite) return 0;
    return value.toInt();
  }

  static Map<String, dynamic> _normalizedEntry(Map raw, [String? boxKey]) {
    final entry = <String, dynamic>{};
    raw.forEach((key, value) => entry[key.toString()] = value);
    final videoId = entry['videoId'];
    if (boxKey != null &&
        boxKey.isNotEmpty &&
        (videoId is! String || videoId.trim().isEmpty)) {
      entry['videoId'] = boxKey;
    }
    entry['plays'] = _safeInt(entry['plays']);
    entry['createdAt'] = _safeInt(entry['createdAt']);
    entry['updatedAt'] = _safeInt(entry['updatedAt']);
    return entry;
  }

  List<Map<String, dynamic>> getList() {
    final list = <Map<String, dynamic>>[];
    for (final item in _box.toMap().entries) {
      final value = item.value;
      if (value is! Map) continue;
      list.add(_normalizedEntry(value, item.key.toString()));
    }
    list.sort(
      (a, b) => (b['updatedAt'] as int).compareTo(a['updatedAt'] as int),
    );
    return list;
  }

  Future<void> add(Map song) async {
    if (GetIt.I<SettingsManager>().playbackHistory) {
      final oldState = _box.get(song['videoId']);
      int timestamp = DateTime.now().millisecondsSinceEpoch;
      if (oldState is Map) {
        final old = Map<String, dynamic>.from(oldState);
        final oldUpdatedAt = _safeInt(old['updatedAt']);
        if (timestamp <= oldUpdatedAt) timestamp = oldUpdatedAt + 1;
        await _box.put(song['videoId'], {
          ...old,
          'plays': _safeInt(old['plays']) + 1,
          'createdAt': _safeInt(old['createdAt']),
          'updatedAt': timestamp,
        });
      } else {
        await _box.put(song['videoId'], {
          ...song,
          'plays': 1,
          'createdAt': timestamp,
          'updatedAt': timestamp,
        });
      }
    }
  }

  Future<void> remove(Map song) async {
    await _box.delete(song['videoId']);
  }

  Future<void> clear() async {
    await _box.clear();
  }

  Future<void> setHistory(Map history) async {
    final normalized = <String, dynamic>{};
    for (final entry in history.entries) {
      if (entry.key is! String ||
          (entry.key as String).trim().isEmpty ||
          entry.value is! Map) {
        throw ArgumentError('Broken history entry.');
      }
      final boxKey = entry.key as String;
      final value = Map<String, dynamic>.from(entry.value as Map);
      final videoId = value['videoId'];
      if (videoId == null) {
        value['videoId'] = boxKey;
      } else if (videoId is! String ||
          videoId.trim().isEmpty ||
          videoId != boxKey) {
        throw ArgumentError('Broken history entry.');
      }
      normalized[boxKey] = _normalizedEntry(value, boxKey);
    }
    await _box.clear();
    await _box.putAll(normalized);
  }

  /// Puts back song history saved with [snapshot] after a failed restore.
  Future<void> restoreSnapshot(Map snapshot) async {
    await _box.clear();
    final normalized = <String, dynamic>{
      for (final entry in snapshot.entries)
        entry.key.toString(): entry.value is Map
            ? _normalizedEntry(entry.value as Map, entry.key.toString())
            : entry.value,
    };
    await _box.putAll(normalized);
  }
}
