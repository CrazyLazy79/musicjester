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
