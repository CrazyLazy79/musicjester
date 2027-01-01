import 'dart:convert';

import 'download_utils.dart';
import 'settings_validation.dart';

/// Reads and checks backup files before any app data is changed.
class BackupCodec {
  static const List<String> sectionKeys = [
    'settings',
    'favourites',
    'playlists',
    'song_history',
    'downloads',
  ];

  static const Set<String> allowedNames = {'Gyawun', 'Music Jester'};

  /// Returns the data map from a backup file, or null when the file is not a
  /// valid backup. Never throws on bad input.
  static Map<String, dynamic>? decode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      if (decoded['type'] != 'backup') return null;
      if (!allowedNames.contains(decoded['name'])) return null;
      final data = decoded['data'];
      if (data is! Map) return null;
      for (final key in sectionKeys) {
        final value = data[key];
        if (value != null && value is! Map) return null;
      }
      return Map<String, dynamic>.from(data);
    } catch (_) {
      return null;
    }
  }

  /// Counts the items in each backup section for the restore preview.
  static Map<String, int> summary(Map<String, dynamic> data) {
    int count(String key) {
      final value = data[key];
      return value is Map ? value.length : 0;
    }

    return {
      'favourites': count('favourites'),
      'playlists': count('playlists'),
      'history': count('song_history'),
      'downloads': count('downloads'),
      'settings': count('settings'),
    };
  }

  static Map<String, dynamic> settingsForRestore(
    Map settings,
    Set<String> privateKeys,
  ) {
    return Map<String, dynamic>.from(settings)..removeWhere(
      (key, _) =>
          privateKeys.contains(key) || !SettingsValidation.isKnownKey(key),
    );
  }

  /// Drops broken download entries and marks downloaded tracks as DELETED
  /// when their file is missing or outside the app music folder.
  static Future<Map<String, dynamic>> prepareDownloads(
    Map downloads,
    Future<bool> Function(String path) exists, {
    required bool Function(String path) isAllowedPath,
  }) async {
    final restored = <String, dynamic>{};
    for (final entry in downloads.entries) {
      final value = entry.value;
      if (value is! Map) continue;
      final map = Map<String, dynamic>.from(value);
      final filePath = map['path'];
      var hasPath = false;
      var allowed = false;
      if (filePath is String && filePath.trim().isNotEmpty) {
        hasPath = true;
        try {
          allowed = isAllowedPath(filePath);
        } catch (_) {
          allowed = false;
        }
      }
      // Never keep a path that points outside the music folder, for any
      // status. A later retry must not reuse another file as a download.
      if (hasPath && !allowed) map.remove('path');
      if (map['status'] == 'DOWNLOADED') {
        var present = false;
        if (hasPath && allowed) {
          try {
            present = await exists(filePath as String);
          } catch (_) {
            present = false;
          }
        }
        if (!present) map['status'] = 'DELETED';
      }
      restored[entry.key.toString()] = map;
    }
    return restored;
  }
}

/// Checked and prepared backup data. Each field is null when the backup does
/// not include that section.
class PreparedBackup {
  final Map<String, dynamic>? settings;
  final Map<String, dynamic>? favourites;
  final Map<String, dynamic>? playlists;
  final Map<String, dynamic>? history;
  final Map<String, dynamic>? downloads;

  const PreparedBackup({
    this.settings,
    this.favourites,
    this.playlists,
    this.history,
    this.downloads,
  });
}

/// Validates all backup sections before any existing app data is changed.
/// Returns null when a section or entry has a bad shape.
Future<PreparedBackup?> prepareBackupForRestore(
  Map<String, dynamic> data, {
  required Set<String> privateSettingsKeys,
  required Future<bool> Function(String path) fileExists,
  required bool Function(String path) isAllowedDownloadPath,
}) async {
  for (final key in BackupCodec.sectionKeys) {
    final value = data[key];
    if (value != null && value is! Map) return null;
  }

  final rawSettings = data['settings'];
  Map<String, dynamic>? settings;
  if (rawSettings != null) {
    final map = _stringKeyMap(rawSettings);
    if (map == null) return null;
    final cleaned = BackupCodec.settingsForRestore(map, privateSettingsKeys);
    if (!SettingsValidation.isValidSettings(cleaned)) return null;
    settings = cleaned;
  }

  Map<String, dynamic>? favourites;
  if (data['favourites'] != null) {
    final map = _stringKeyMap(data['favourites']);
    if (map == null) return null;
    final checked = <String, dynamic>{};
    for (final entry in map.entries) {
      if (entry.key.trim().isEmpty) return null;
      final song = _stringKeyMap(entry.value);
      if (song == null || !SettingsValidation.isBackupValue(song)) {
        return null;
      }
      final videoId = song['videoId'];
      if (videoId is! String || videoId.trim().isEmpty) return null;
      if (song['createdAt'] != null && song['createdAt'] is! num) return null;
      checked[entry.key] = song;
    }
    favourites = checked;
  }

  Map<String, dynamic>? playlists;
  if (data['playlists'] != null) {
    final map = _stringKeyMap(data['playlists']);
    if (map == null) return null;
    final checked = <String, dynamic>{};
    for (final entry in map.entries) {
      if (entry.key.trim().isEmpty) return null;
      final playlist = _stringKeyMap(entry.value);
      if (playlist == null || !SettingsValidation.isBackupValue(playlist)) {
        return null;
      }
      final title = playlist['title'];
      if (title != null && title is! String) return null;
      final predefined = playlist['isPredefined'];
      if (predefined != null && predefined is! bool) return null;
      final songs = playlist['songs'];
      if (songs != null) {
        if (songs is! List) return null;
        for (final song in songs) {
          if (_stringKeyMap(song) == null) return null;
        }
      }
      checked[entry.key] = playlist;
    }
    playlists = checked;
  }

  Map<String, dynamic>? history;
  if (data['song_history'] != null) {
    final map = _stringKeyMap(data['song_history']);
    if (map == null) return null;
    final checked = <String, dynamic>{};
    for (final entry in map.entries) {
      if (entry.key.trim().isEmpty) return null;
      final song = _stringKeyMap(entry.value);
      if (song == null || !SettingsValidation.isBackupValue(song)) {
        return null;
      }
      final videoId = song['videoId'];
      if (videoId == null) {
        // The box key is the authoritative record ID. Fill a missing videoId
        // from it so restored history entries can be played and removed.
        song['videoId'] = entry.key;
      } else if (videoId is! String ||
          videoId.trim().isEmpty ||
          videoId != entry.key) {
        return null;
      }
      checked[entry.key] = song;
    }
    history = checked;
  }

  Map<String, dynamic>? downloads;
  if (data['downloads'] != null) {
    final map = _stringKeyMap(data['downloads']);
    if (map == null) return null;
    final checked = <String, dynamic>{};
    for (final entry in map.entries) {
      if (!isSafeDownloadId(entry.key)) return null;
      final song = _stringKeyMap(entry.value);
      if (song == null || !SettingsValidation.isBackupValue(song)) {
        return null;
      }
      final status = song['status'];
      if (status != null && status is! String) return null;
      final path = song['path'];
      if (path != null && path is! String) return null;
      final videoId = song['videoId'];
      if (videoId != null) {
        if (!isSafeDownloadId(videoId)) return null;
        if (videoId != entry.key) return null;
      }
      // The box key is the authoritative record ID. Fill a missing videoId
      // from it so restore calls never receive a record without an ID.
      song['videoId'] = entry.key;
      checked[entry.key] = song;
    }
    downloads = await BackupCodec.prepareDownloads(
      checked,
      fileExists,
      isAllowedPath: isAllowedDownloadPath,
    );
  }

  return PreparedBackup(
    settings: settings,
    favourites: favourites,
    playlists: playlists,
    history: history,
    downloads: downloads,
  );
}

Map<String, dynamic>? _stringKeyMap(Object? raw) {
  if (raw is! Map) return null;
  final result = <String, dynamic>{};
  for (final entry in raw.entries) {
    if (entry.key is! String) return null;
    result[entry.key as String] = entry.value;
  }
  return result;
}
