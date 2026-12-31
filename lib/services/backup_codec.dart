import 'dart:convert';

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
    return Map<String, dynamic>.from(settings)
      ..removeWhere((key, _) => privateKeys.contains(key));
  }

  /// Drops broken download entries and marks downloaded tracks as DELETED
  /// when their file does not exist on this device.
  static Future<Map<String, dynamic>> prepareDownloads(
    Map downloads,
    Future<bool> Function(String path) exists,
  ) async {
    final restored = <String, dynamic>{};
    for (final entry in downloads.entries) {
      final value = entry.value;
      if (value is! Map) continue;
      final map = Map<String, dynamic>.from(value);
      if (map['status'] == 'DOWNLOADED') {
        final filePath = map['path'];
        final present = filePath is String && await exists(filePath);
        if (!present) {
          map['status'] = 'DELETED';
        }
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
}) async {
  for (final key in BackupCodec.sectionKeys) {
    final value = data[key];
    if (value != null && value is! Map) return null;
  }

  final rawSettings = data['settings'];
  Map<String, dynamic>? settings;
  if (rawSettings != null) {
    final map = _stringKeyMap(rawSettings);
    if (map == null || !_validSettings(map)) return null;
    settings = BackupCodec.settingsForRestore(map, privateSettingsKeys);
  }

  Map<String, dynamic>? favourites;
  if (data['favourites'] != null) {
    final map = _stringKeyMap(data['favourites']);
    if (map == null) return null;
    final checked = <String, dynamic>{};
    for (final entry in map.entries) {
      if (entry.key.trim().isEmpty) return null;
      final song = _stringKeyMap(entry.value);
      if (song == null || !_isBackupValue(song)) return null;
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
      if (playlist == null || !_isBackupValue(playlist)) return null;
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
      if (song == null || !_isBackupValue(song)) return null;
      final videoId = song['videoId'];
      if (videoId != null && (videoId is! String || videoId.trim().isEmpty)) {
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
      if (entry.key.trim().isEmpty) return null;
      final song = _stringKeyMap(entry.value);
      if (song == null || !_isBackupValue(song)) return null;
      final status = song['status'];
      if (status != null && status is! String) return null;
      final path = song['path'];
      if (path != null && path is! String) return null;
      final videoId = song['videoId'];
      if (videoId != null && videoId is! String) return null;
      checked[entry.key] = song;
    }
    downloads = await BackupCodec.prepareDownloads(checked, fileExists);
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

bool _isBackupValue(Object? value) {
  if (value == null || value is num || value is bool || value is String) {
    return true;
  }
  if (value is List) return value.every(_isBackupValue);
  if (value is Map) {
    for (final entry in value.entries) {
      if (entry.key is! String || !_isBackupValue(entry.value)) return false;
    }
    return true;
  }
  return false;
}

bool _validSettings(Map<String, dynamic> settings) {
  for (final entry in settings.entries) {
    if (entry.key.trim().isEmpty || !_isBackupValue(entry.value)) return false;
  }
  bool wrong(String key, bool Function(Object?) check) {
    return settings.containsKey(key) && !check(settings[key]);
  }

  if (wrong('THEME_MODE', (v) => v is num)) return false;
  if (wrong('THEME_PRESET', (v) => v is String)) return false;
  if (wrong('LANGUAGE', (v) => v is String)) return false;
  if (wrong('AUTO_DETECT_COUNTRY', (v) => v is bool)) return false;
  if (wrong('COUNTRY_MUSIC_FIRST', (v) => v is bool)) return false;
  if (wrong('LOCATION', (v) => v is String)) return false;
  if (wrong('SEARCH_SOURCES', (v) => v is List)) return false;
  if (wrong('LYRICS_OFFSETS', (v) => v is Map)) return false;
  if (wrong('SEARCH_HISTORY', (v) => v is bool)) return false;
  if (wrong('PLAYBACK_HISTORY', (v) => v is bool)) return false;
  if (wrong('AUTOFETCH_SONGS', (v) => v is bool)) return false;
  if (wrong('GAPLESS_PLAYBACK', (v) => v is bool)) return false;
  if (wrong('PLAY_DOWNLOADS_FIRST', (v) => v is bool)) return false;
  if (wrong('CROSSFADE_SECONDS', (v) => v is num)) return false;
  return true;
}
