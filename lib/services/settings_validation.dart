/// One place for settings and backup value validation.
class SettingsValidation {
  static const Set<String> _boolKeys = {
    'AUTO_DETECT_COUNTRY',
    'COUNTRY_MUSIC_FIRST',
    'AUTOFETCH_SONGS',
    'SEARCH_HISTORY',
    'PLAYBACK_HISTORY',
    'TRANSLATE_LYRICS',
    'PERSONALISED_CONTENT',
    'SKIP_SILENCE',
    'GAPLESS_PLAYBACK',
    'PLAY_DOWNLOADS_FIRST',
    'EQUALIZER_ENABLED',
    'LOUDNESS_ENABLED',
    'AMOLED_BLACK',
    'DYNAMIC_COLORS',
  };

  static const Set<String> _stringKeys = {
    'APP_FOLDER',
    'YT_VISITOR_ID',
    'YT_API_KEY',
    'YT_CLIENT_NAME',
    'YT_CLIENT_VERSION',
    'LASTFM_API_KEY',
    'LASTFM_API_SECRET',
    'LASTFM_API_SECRET_ENC',
    'LASTFM_SESSION_KEY',
    'LASTFM_SESSION_KEY_ENC',
    'LASTFM_USERNAME',
    'JAMENDO_CLIENT_ID',
  };

  static const int maxEqualizerBands = 32;
  static const double minEqualizerGain = -15.0;
  static const double maxEqualizerGain = 15.0;
  static const double minLoudnessGain = -1.0;
  static const double maxLoudnessGain = 1.0;

  static final Map<String, bool Function(Object?)> _rules = {
    'THEME_MODE': (v) => v is int && v >= 0 && v < 3,
    'THEME_PRESET': (v) => v is String,
    'LANGUAGE': (v) => v is String,
    'LOCATION': (v) => v is String,
    'ACCENT_COLOR': (v) => v == null || (v is int && v >= 0 && v <= 0xFFFFFFFF),
    'STREAMING_QUALITY': (v) => v is int && v >= 0 && v < 2,
    'DOWNLOAD_QUALITY': (v) => v is int && v >= 0 && v < 2,
    'CROSSFADE_SECONDS': (v) => v is int && v >= 0,
    'EQUALIZER_PARAMETERS': isValidEqualizerParameters,
    'LYRICS_OFFSETS': (v) =>
        v is Map &&
        v.entries.every((entry) => entry.key is String && entry.value is num),
    'SEARCH_SOURCES': (v) => v is List && v.every((item) => item is String),
    'LOUDNESS_TARGET_GAIN': (v) =>
        v is num && v.isFinite && v >= minLoudnessGain && v <= maxLoudnessGain,
    'RECENT_FOLDERS': (v) => v is List && v.every((item) => item is String),
    'YTMUSIC_AUTH': (v) => v == null || v is String,
    for (final key in _boolKeys) key: (v) => v is bool,
    for (final key in _stringKeys) key: (v) => v == null || v is String,
  };

  static final Set<String> knownKeys = Set.unmodifiable(_rules.keys);

  static bool isKnownKey(String key) => knownKeys.contains(key);

  /// True when [key] is a known setting and [value] has a valid shape.
  static bool isValidValue(String key, Object? value) {
    if (!isBackupValue(value)) return false;
    return _rules[key]?.call(value) ?? false;
  }

  static bool isBackupValue(Object? value) {
    if (value is num) return value.isFinite;
    if (value == null || value is bool || value is String) return true;
    if (value is List) return value.every(isBackupValue);
    if (value is Map) {
      for (final entry in value.entries) {
        if (entry.key is! String || !isBackupValue(entry.value)) return false;
      }
      return true;
    }
    return false;
  }

  static bool isValidEqualizerParameters(Object? value) {
    if (value is! Map) return false;
    for (final entry in value.entries) {
      if (entry.key is! String || !isBackupValue(entry.value)) return false;
    }
    if (value.isEmpty) return true;
    final bands = value['bands'];
    if (bands is! List || bands.isEmpty || bands.length > maxEqualizerBands) {
      return false;
    }
    for (final band in bands) {
      if (band is! Map) return false;
      for (final entry in band.entries) {
        if (entry.key is! String || !isBackupValue(entry.value)) return false;
      }
      final gain = band['gain'];
      if (gain is! num || !gain.isFinite) return false;
      if (gain < minEqualizerGain || gain > maxEqualizerGain) return false;
      final index = band['index'];
      if (index != null &&
          (index is! int || index < 0 || index >= bands.length)) {
        return false;
      }
      final frequency = band['centerFrequency'];
      if (frequency != null &&
          (frequency is! num || !frequency.isFinite || frequency < 0)) {
        return false;
      }
    }
    final minDb = value['minDecibels'];
    final maxDb = value['maxDecibels'];
    if (minDb != null && (minDb is! num || !minDb.isFinite)) return false;
    if (maxDb != null && (maxDb is! num || !maxDb.isFinite)) return false;
    if (minDb is num && maxDb is num && minDb > maxDb) return false;
    return true;
  }

  /// Returns the first invalid setting key, or null when all values are valid.
  static String? firstInvalidKey(Map value) {
    for (final entry in value.entries) {
      final key = entry.key;
      if (key is! String ||
          key.trim().isEmpty ||
          !isValidValue(key, entry.value)) {
        return key is String ? key : key.toString();
      }
    }
    return null;
  }

  static bool isValidSettings(Map<String, dynamic> settings) =>
      firstInvalidKey(settings) == null;

  static void validateIncoming(Map value) {
    final invalid = firstInvalidKey(value);
    if (invalid != null) {
      throw ArgumentError.value(
        value[invalid],
        invalid,
        'Invalid setting value',
      );
    }
  }
}
