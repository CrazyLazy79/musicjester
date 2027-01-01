import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gyawun/services/country_data.dart';
import 'package:gyawun/services/crossfade.dart';
import 'package:gyawun/services/file_storage.dart';
import 'package:gyawun/services/lyrics_timing.dart';
import 'package:gyawun/services/secret_box.dart';
import 'package:gyawun/services/settings_validation.dart';
import 'package:gyawun/themes/theme_presets.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path/path.dart' as p;

class SettingsManager extends ChangeNotifier {
  final Box _box;
  final SecretBox _secretBox;
  static const String _lastFmSecretBoxKey = 'LASTFM_API_SECRET_ENC';
  static const String _lastFmSessionBoxKey = 'LASTFM_SESSION_KEY_ENC';
  static const String _lastFmLegacySecretKey = 'LASTFM_API_SECRET';
  static const String _lastFmLegacySessionKey = 'LASTFM_SESSION_KEY';

  ThemeMode _themeMode = ThemeMode.dark;
  final List<ThemeMode> _themeModes = [
    ThemeMode.system,
    ThemeMode.light,
    ThemeMode.dark,
  ];
  AppThemePreset _themePreset = AppThemePreset.jester;
  late Map<String, String> _location;
  bool _autoDetectCountry = true;
  bool _countryMusicFirst = true;
  late Map<String, String> _language;
  bool _autofetchSongs = true;
  final List<AudioQuality> _audioQualities = [
    AudioQuality.high,
    AudioQuality.low,
  ];

  AudioQuality _streamingQuality = AudioQuality.high;
  AudioQuality _downloadQuality = AudioQuality.high;
  bool _skipSilence = false;
  bool _gaplessPlayback = true;
  bool _playDownloadsFirst = true;
  int _crossfadeSeconds = 0;
  Map<String, int> _lyricsOffsets = {};
  Color? _accentColor;
  bool _amoledBlack = true;
  bool _dynamicColors = false;
  bool _equalizerEnabled = false;
  Map _equalizerParameters = {};
  bool _loudnessEnabled = false;
  double _loudnessTargetGain = 0.0;
  bool _searchHistory = true;
  Set<String>? _savedSearchSources;
  bool _translateLyrics = false;
  bool _playbackHistory = true;
  bool _personalisedContent = true;
  String? _visitorId;
  String? _apiKey;
  String? _clientName;
  String? _clientVersion;
  String? _lastFmApiKey;
  String? _lastFmApiSecret;
  String? _lastFmSessionKey;
  String? _lastFmUsername;
  String? _jamendoClientId;
  String _appFolder = FileStorage.defaultPath;
  List<String> _recentFolders = [];

  ThemeMode get themeMode => _themeMode;
  List<ThemeMode> get themeModes => _themeModes;
  AppThemePreset get themePreset => _themePreset;
  Map<String, String> get location => _location;
  List<Map<String, String>> get locations => countries;
  bool get autoDetectCountry => _autoDetectCountry;
  bool get countryMusicFirst => _countryMusicFirst;
  Map<String, String> get language => _language;
  bool get autofetchSongs => _autofetchSongs;
  List<Map<String, String>> get languages => _languages;
  List<AudioQuality> get audioQualities => _audioQualities;
  AudioQuality get streamingQuality => _streamingQuality;
  AudioQuality get downloadQuality => _downloadQuality;
  bool get skipSilence => _skipSilence;
  bool get gaplessPlayback => _gaplessPlayback;
  bool get playDownloadsFirst => _playDownloadsFirst;
  int get crossfadeSeconds => _crossfadeSeconds;

  /// Saved lyrics offset in milliseconds for [songId]. Zero when not set.
  int lyricsOffsetFor(String songId) => _lyricsOffsets[songId] ?? 0;

  Map<String, int> get lyricsOffsets => Map.unmodifiable(_lyricsOffsets);

  Color? get accentColor => _accentColor;
  bool get amoledBlack => _amoledBlack;
  bool get dynamicColors => _dynamicColors;
  bool get loudnessEnabled => _loudnessEnabled;
  double get loudnessTargetGain => _loudnessTargetGain;
  bool get equalizerEnabled => _equalizerEnabled;
  Map get equalizerParameters => _equalizerParameters;
  List<double> get equalizerBandsGain {
    final bands = _equalizerParameters['bands'];
    if (bands is! List) return [];
    return [
      for (final band in bands)
        if (band is Map && band['gain'] is num)
          (band['gain'] as num).toDouble(),
    ];
  }

  bool get searchHistory => _searchHistory;

  /// Saved search source names. Null when the user has not changed them yet.
  Set<String>? get savedSearchSources => _savedSearchSources == null
      ? null
      : Set.unmodifiable(_savedSearchSources!);

  bool get translateLyrics => _translateLyrics;
  bool get playbackHistory => _playbackHistory;
  bool get personalisedContent => _personalisedContent;
  String? get visitorId => _visitorId;
  String? get apiKey => _apiKey;
  String? get clientName => _clientName;
  String? get clientVersion => _clientVersion;
  String? get lastFmApiKey => _lastFmApiKey;
  String? get lastFmApiSecret => _lastFmApiSecret;
  String? get lastFmSessionKey => _lastFmSessionKey;
  String? get lastFmUsername => _lastFmUsername;
  String? get jamendoClientId => _jamendoClientId;
  bool get lastFmConnected =>
      (_lastFmSessionKey?.isNotEmpty ?? false) &&
      (_lastFmApiKey?.isNotEmpty ?? false) &&
      (_lastFmApiSecret?.isNotEmpty ?? false);
  String get appFolder => _appFolder;
  List<String> get recentFolders => List.unmodifiable(_recentFolders);

  /// The device encryption box shared with other services that save secrets.
  SecretBox get secretBox => _secretBox;

  static const Set<String> privateBackupKeys = {
    'APP_FOLDER',
    'RECENT_FOLDERS',
    'YTMUSIC_AUTH',
    'LASTFM_API_KEY',
    'LASTFM_API_SECRET',
    'LASTFM_API_SECRET_ENC',
    'LASTFM_SESSION_KEY',
    'LASTFM_SESSION_KEY_ENC',
    'LASTFM_USERNAME',
    'JAMENDO_CLIENT_ID',
    'YT_VISITOR_ID',
    'YT_API_KEY',
  };

  Map<String, dynamic> get settingsForBackup {
    final data = <String, dynamic>{};
    for (final entry in _box.toMap().entries) {
      final key = entry.key;
      if (key is String &&
          !privateBackupKeys.contains(key) &&
          SettingsValidation.isValidValue(key, entry.value)) {
        data[key] = entry.value;
      }
    }
    return data;
  }

  SettingsManager._(this._box, this._secretBox);

  static Future<SettingsManager> create({SecretBox? secretBox}) async {
    final boxName = 'SETTINGS';
    await Hive.openBox(boxName);
    final box = Hive.box(boxName);
    final cipher = await _loadSecretBox(box, secretBox);
    final instance = SettingsManager._(box, cipher);
    await instance._migrateSecrets();
    instance._init();
    return instance;
  }

  static Future<SecretBox> _loadSecretBox(Box box, SecretBox? injected) async {
    if (injected != null) return injected;
    try {
      return await SecretBox.load();
    } catch (_) {
      // Tests and unusual setups may not have a platform support folder.
    }
    final boxPath = box.path;
    if (boxPath != null) {
      try {
        return await SecretBox.load(
          file: File(p.join(p.dirname(boxPath), 'remote_key.bin')),
        );
      } catch (_) {
        // Fall back to a temporary key below.
      }
    }
    // Keep one shared box for this run even when no key can be saved.
    return SecretBox.generate(persistent: false);
  }

  Future<void> _migrateSecrets() async {
    final cipher = _secretBox;
    if (!cipher.canPersist) return;
    for (final pair in const [
      (_lastFmLegacySecretKey, _lastFmSecretBoxKey),
      (_lastFmLegacySessionKey, _lastFmSessionBoxKey),
    ]) {
      final legacyKey = pair.$1;
      final encryptedKey = pair.$2;
      final legacy = _box.get(legacyKey);
      if (legacy == null) continue;
      if (legacy is String && legacy.isNotEmpty) {
        final existing = _box.get(encryptedKey);
        final existingPlain = existing is String && existing.isNotEmpty
            ? cipher.decrypt(existing)
            : null;
        if (existingPlain == null) {
          await _box.put(encryptedKey, cipher.encrypt(legacy));
        }
      }
      await _box.delete(legacyKey);
    }
  }

  String? _readSecret(String encryptedKey, String legacyKey) {
    final encrypted = _box.get(encryptedKey);
    if (encrypted is String && encrypted.isNotEmpty) {
      final plain = _secretBox.decrypt(encrypted);
      if (plain != null) return plain;
    }
    final legacy = _box.get(legacyKey);
    return legacy is String && legacy.isNotEmpty ? legacy : null;
  }

  void _writeSecret(String encryptedKey, String legacyKey, String? value) {
    final clean = (value == null || value.isEmpty) ? null : value;
    final cipher = _secretBox;
    if (cipher.canPersist) {
      _box.put(encryptedKey, clean == null ? null : cipher.encrypt(clean));
      _box.delete(legacyKey);
    } else {
      // Keep the secret as a temporary legacy value when the device key
      // cannot be persisted. The next working startup encrypts it.
      _box.put(legacyKey, clean);
      _box.delete(encryptedKey);
    }
  }

  static bool _safeBool(Object? value, bool fallback) =>
      value is bool ? value : fallback;

  static int _safeInt(Object? value, int fallback) {
    if (value is int) return value;
    if (value is double && value.isFinite && value == value.roundToDouble()) {
      return value.toInt();
    }
    return fallback;
  }

  static double _safeDouble(Object? value, double fallback) {
    if (value is int) return value.toDouble();
    if (value is double && value.isFinite) return value;
    return fallback;
  }

  static String? _safeString(Object? value) => value is String ? value : null;

  static int _safeIndex(Object? value, int length, int fallback) {
    final index = _safeInt(value, -1);
    return index >= 0 && index < length ? index : fallback;
  }

  static Color? _safeColor(Object? value) {
    if (value is! int) return null;
    if (value < 0 || value > 0xFFFFFFFF) return null;
    return Color(value);
  }

  static Map _sanitizeEqualizerParameters(Object? value) {
    if (value is! Map) return {};
    if (value.isEmpty) return {};
    if (!SettingsValidation.isValidEqualizerParameters(value)) return {};
    return Map<String, dynamic>.from(value);
  }

  void _init() {
    final themeIndex = _safeIndex(
      _box.get('THEME_MODE'),
      _themeModes.length,
      2,
    );
    _themeMode = _themeModes[themeIndex];
    _themePreset = AppThemePreset.fromName(_box.get('THEME_PRESET'));
    final savedLanguage = _safeString(_box.get('LANGUAGE'));
    _language = _languages.firstWhere(
      (language) => language['value'] == (savedLanguage ?? 'en-IN'),
      orElse: () =>
          _languages.firstWhere((language) => language['value'] == 'en-IN'),
    );
    _autofetchSongs = _safeBool(_box.get('AUTOFETCH_SONGS'), true);
    _accentColor = _safeColor(_box.get('ACCENT_COLOR'));
    _amoledBlack = _safeBool(_box.get('AMOLED_BLACK'), true);
    _dynamicColors = _safeBool(_box.get('DYNAMIC_COLORS'), false);

    final savedLocation = _safeString(_box.get('LOCATION'));
    final hasAutoDetect = _box.containsKey('AUTO_DETECT_COUNTRY');
    _autoDetectCountry = hasAutoDetect
        ? _safeBool(_box.get('AUTO_DETECT_COUNTRY'), false)
        : savedLocation == null;
    if (!hasAutoDetect) {
      _box.put('AUTO_DETECT_COUNTRY', _autoDetectCountry);
    }
    _countryMusicFirst = _safeBool(_box.get('COUNTRY_MUSIC_FIRST'), true);
    final storedLocation = countries.firstWhere(
      (country) => country['value'] == (savedLocation ?? 'IN'),
      orElse: () => countries.firstWhere((country) => country['value'] == 'IN'),
    );
    final detectedLocation = _autoDetectCountry
        ? detectCountryFromDevice()
        : null;
    _location = detectedLocation ?? storedLocation;
    if (detectedLocation != null &&
        detectedLocation['value'] != storedLocation['value']) {
      _box.put('LOCATION', detectedLocation['value']);
    }

    _streamingQuality =
        _audioQualities[_safeIndex(
          _box.get('STREAMING_QUALITY'),
          _audioQualities.length,
          0,
        )];
    _downloadQuality =
        _audioQualities[_safeIndex(
          _box.get('DOWNLOAD_QUALITY'),
          _audioQualities.length,
          0,
        )];
    _skipSilence = _safeBool(_box.get('SKIP_SILENCE'), false);
    _gaplessPlayback = _safeBool(_box.get('GAPLESS_PLAYBACK'), true);
    _playDownloadsFirst = _safeBool(_box.get('PLAY_DOWNLOADS_FIRST'), true);
    _crossfadeSeconds = normalizeCrossfadeSeconds(
      _safeInt(_box.get('CROSSFADE_SECONDS'), 0),
    );
    _lyricsOffsets = normalizeLyricsOffsets(_box.get('LYRICS_OFFSETS'));
    _equalizerEnabled = _safeBool(_box.get('EQUALIZER_ENABLED'), false);
    _loudnessEnabled = _safeBool(_box.get('LOUDNESS_ENABLED'), false);
    _loudnessTargetGain = _safeDouble(_box.get('LOUDNESS_TARGET_GAIN'), 0.0)
        .clamp(
          SettingsValidation.minLoudnessGain,
          SettingsValidation.maxLoudnessGain,
        )
        .toDouble();
    _equalizerParameters = _sanitizeEqualizerParameters(
      _box.get('EQUALIZER_PARAMETERS'),
    );
    _searchHistory = _safeBool(_box.get('SEARCH_HISTORY'), true);
    final savedSources = _box.get('SEARCH_SOURCES');
    _savedSearchSources = savedSources is List
        ? savedSources.whereType<String>().toSet()
        : null;
    _translateLyrics = _safeBool(_box.get('TRANSLATE_LYRICS'), false);
    _playbackHistory = _safeBool(_box.get('PLAYBACK_HISTORY'), true);
    _personalisedContent = _safeBool(_box.get('PERSONALISED_CONTENT'), true);
    _visitorId = _safeString(_box.get('YT_VISITOR_ID'));
    _apiKey = _safeString(_box.get('YT_API_KEY'));
    _clientName = _safeString(_box.get('YT_CLIENT_NAME'));
    _clientVersion = _safeString(_box.get('YT_CLIENT_VERSION'));
    _lastFmApiKey = _safeString(_box.get('LASTFM_API_KEY'));
    _lastFmApiSecret = _readSecret(_lastFmSecretBoxKey, _lastFmLegacySecretKey);
    _lastFmSessionKey = _readSecret(
      _lastFmSessionBoxKey,
      _lastFmLegacySessionKey,
    );
    _lastFmUsername = _safeString(_box.get('LASTFM_USERNAME'));
    _jamendoClientId = _safeString(_box.get('JAMENDO_CLIENT_ID'));
    _appFolder = _safeString(_box.get('APP_FOLDER')) ?? FileStorage.defaultPath;
    final recent = _box.get('RECENT_FOLDERS');
    _recentFolders = recent is List
        ? recent.whereType<String>().where((path) => path.isNotEmpty).toList()
        : [];
  }

  Future<void> addRecentFolder(String path) async {
    final value = path.trim();
    if (value.isEmpty) return;
    _recentFolders.remove(value);
    _recentFolders.insert(0, value);
    if (_recentFolders.length > 5) {
      _recentFolders = _recentFolders.sublist(0, 5);
    }
    await _box.put('RECENT_FOLDERS', _recentFolders);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _box.put('THEME_MODE', _themeModes.indexOf(mode));
    _themeMode = mode;

    notifyListeners();
  }

  set themePreset(AppThemePreset preset) {
    _box.put('THEME_PRESET', preset.name);
    _themePreset = preset;
    if (_accentColor != null) {
      _box.put('ACCENT_COLOR', null);
      _accentColor = null;
    }
    notifyListeners();
  }

  set searchHistory(bool value) {
    _box.put('SEARCH_HISTORY', value);
    _searchHistory = value;
    notifyListeners();
  }

  void setSearchSources(Set<String> names) {
    _savedSearchSources = Set.of(names);
    _box.put('SEARCH_SOURCES', names.toList());
    notifyListeners();
  }

  set translateLyrics(bool value) {
    _box.put('TRANSLATE_LYRICS', value);
    _translateLyrics = value;
    notifyListeners();
  }

  set playbackHistory(bool value) {
    _box.put('PLAYBACK_HISTORY', value);
    _playbackHistory = value;
    notifyListeners();
  }

  set personalisedContent(bool value) {
    _box.put('PERSONALISED_CONTENT', value);
    _personalisedContent = value;
    notifyListeners();
  }

  set visitorId(String? value) {
    _box.put('YT_VISITOR_ID', value);
    _visitorId = value;
    notifyListeners();
  }

  set apiKey(String? value) {
    _box.put('YT_API_KEY', value);
    _apiKey = value;
    notifyListeners();
  }

  set clientName(String? value) {
    _box.put('YT_CLIENT_NAME', value);
    _clientName = value;
    notifyListeners();
  }

  set clientVersion(String? value) {
    _box.put('YT_CLIENT_VERSION', value);
    _clientVersion = value;
    notifyListeners();
  }

  /// Free Jamendo client ID. Null or empty means Jamendo is not set up.
  set jamendoClientId(String? value) {
    final trimmed = value?.trim();
    final clean = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    _box.put('JAMENDO_CLIENT_ID', clean);
    _jamendoClientId = clean;
    notifyListeners();
  }

  set appFolder(String value) {
    _box.put('APP_FOLDER', value);
    _appFolder = value;
    notifyListeners();
  }

  void setLastFmApiKeys({required String apiKey, required String apiSecret}) {
    _box.put('LASTFM_API_KEY', apiKey);
    _writeSecret(_lastFmSecretBoxKey, _lastFmLegacySecretKey, apiSecret);
    _lastFmApiKey = apiKey;
    _lastFmApiSecret = apiSecret;
    notifyListeners();
  }

  void setLastFmSession({String? sessionKey, String? username}) {
    _writeSecret(_lastFmSessionBoxKey, _lastFmLegacySessionKey, sessionKey);
    _box.put('LASTFM_USERNAME', username);
    _lastFmSessionKey = sessionKey;
    _lastFmUsername = username;
    notifyListeners();
  }

  set location(Map<String, String> value) {
    _box.put('LOCATION', value['value']);
    _box.put('AUTO_DETECT_COUNTRY', false);
    _location = value;
    _autoDetectCountry = false;
    notifyListeners();
  }

  set autoDetectCountry(bool value) {
    _box.put('AUTO_DETECT_COUNTRY', value);
    _autoDetectCountry = value;
    if (value) {
      final detected = detectCountryFromDevice();
      if (detected != null) {
        _box.put('LOCATION', detected['value']);
        _location = detected;
      }
    }
    notifyListeners();
  }

  set countryMusicFirst(bool value) {
    _box.put('COUNTRY_MUSIC_FIRST', value);
    _countryMusicFirst = value;
    notifyListeners();
  }

  set language(Map<String, String> value) {
    _box.put('LANGUAGE', value['value']);
    _language = value;
    notifyListeners();
  }

  set autofetchSongs(bool value) {
    _box.put('AUTOFETCH_SONGS', value);
    _autofetchSongs = value;
    notifyListeners();
  }

  set streamingQuality(AudioQuality value) {
    _box.put('STREAMING_QUALITY', _audioQualities.indexOf(value));
    _streamingQuality = value;
    notifyListeners();
  }

  set downloadQuality(AudioQuality value) {
    _box.put('DOWNLOAD_QUALITY', _audioQualities.indexOf(value));
    _downloadQuality = value;
    notifyListeners();
  }

  set skipSilence(bool value) {
    _box.put('SKIP_SILENCE', value);
    _skipSilence = value;
    notifyListeners();
  }

  set gaplessPlayback(bool value) {
    _box.put('GAPLESS_PLAYBACK', value);
    _gaplessPlayback = value;
    notifyListeners();
  }

  set playDownloadsFirst(bool value) {
    _box.put('PLAY_DOWNLOADS_FIRST', value);
    _playDownloadsFirst = value;
    notifyListeners();
  }

  set crossfadeSeconds(int value) {
    final seconds = normalizeCrossfadeSeconds(value);
    _box.put('CROSSFADE_SECONDS', seconds);
    _crossfadeSeconds = seconds;
    notifyListeners();
  }

  /// Saves the lyrics offset for one song. Zero removes the saved value.
  void setLyricsOffset(String songId, int value) {
    if (songId.isEmpty) return;
    final offset = normalizeLyricsOffsetMs(value);
    final next = Map<String, int>.from(_lyricsOffsets);
    if (offset == 0) {
      next.remove(songId);
    } else {
      next[songId] = offset;
    }
    _lyricsOffsets = next;
    _box.put('LYRICS_OFFSETS', next);
    notifyListeners();
  }

  set accentColor(Color? color) {
    int? c = color?.toARGB32();
    _box.put('ACCENT_COLOR', c);
    _accentColor = color;
    notifyListeners();
  }

  set amoledBlack(bool val) {
    _box.put('AMOLED_BLACK', val);
    _amoledBlack = val;
    notifyListeners();
  }

  set dynamicColors(bool isMaterial) {
    _box.put('DYNAMIC_COLORS', isMaterial);
    _dynamicColors = isMaterial;
    notifyListeners();
  }

  set equalizerEnabled(bool enabled) {
    _box.put('EQUALIZER_ENABLED', enabled);
    _equalizerEnabled = enabled;
    notifyListeners();
  }

  Future<void> setEqualizerParameters(Map value) async {
    final clean = _sanitizeEqualizerParameters(value);
    await _box.put('EQUALIZER_PARAMETERS', clean);
    _equalizerParameters = clean;
    notifyListeners();
  }

  Future<void> setEqualizerBandsGain(int index, double value) async {
    final bands = _equalizerParameters['bands'];
    if (bands is! List ||
        index < 0 ||
        index >= bands.length ||
        bands[index] is! Map) {
      return;
    }
    final band = bands[index] as Map;
    if (band['gain'] is! num || !value.isFinite) return;
    band['gain'] = value
        .clamp(
          SettingsValidation.minEqualizerGain,
          SettingsValidation.maxEqualizerGain,
        )
        .toDouble();
    await _box.put('EQUALIZER_PARAMETERS', _equalizerParameters);
    notifyListeners();
  }

  // ignore: strict_top_level_inference
  set loudnessEnabled(enabled) {
    _box.put('LOUDNESS_ENABLED', enabled);
    _loudnessEnabled = enabled;
    notifyListeners();
  }

  set loudnessTargetGain(double value) {
    if (!value.isFinite) return;
    final safe = value
        .clamp(
          SettingsValidation.minLoudnessGain,
          SettingsValidation.maxLoudnessGain,
        )
        .toDouble();
    _box.put('LOUDNESS_TARGET_GAIN', safe);
    _loudnessTargetGain = safe;
    notifyListeners();
  }

  /// Writes and removes a temporary key to check that settings can be saved.
  Future<bool> testWrite() async {
    final key = '_CHECK_${DateTime.now().microsecondsSinceEpoch}';
    try {
      await _box.put(key, true);
      final value = _box.get(key);
      await _box.delete(key);
      return value == true;
    } catch (_) {
      return false;
    }
  }

  /// Updates only the settings that are present in [value].
  Future<void> setSettings(Map value) =>
      _applySettings(value, replacePublic: false);

  /// Replaces all public settings with [value] for a backup restore.
  Future<void> replacePublicSettings(Map value) =>
      _applySettings(value, replacePublic: true);

  Future<void> _applySettings(Map value, {required bool replacePublic}) async {
    SettingsValidation.validateIncoming(value);
    final incoming = Map<String, dynamic>.from(value);
    final legacySecret = incoming.remove(_lastFmLegacySecretKey);
    final legacySession = incoming.remove(_lastFmLegacySessionKey);
    // A restore resets known public keys that the backup does not include so
    // they return to their defaults. Keep private keys and unknown runtime
    // keys untouched.
    if (replacePublic) {
      for (final key in SettingsValidation.knownKeys) {
        if (privateBackupKeys.contains(key)) continue;
        if (!incoming.containsKey(key)) {
          await _box.delete(key);
        }
      }
    }
    for (final entry in incoming.entries) {
      await _box.put(entry.key, entry.value);
    }
    if (value.containsKey(_lastFmLegacySecretKey)) {
      _writeSecret(
        _lastFmSecretBoxKey,
        _lastFmLegacySecretKey,
        legacySecret is String ? legacySecret : null,
      );
    }
    if (value.containsKey(_lastFmLegacySessionKey)) {
      _writeSecret(
        _lastFmSessionBoxKey,
        _lastFmLegacySessionKey,
        legacySession is String ? legacySession : null,
      );
    }
    if (value.containsKey('LOCATION') &&
        !value.containsKey('AUTO_DETECT_COUNTRY')) {
      await _box.put('AUTO_DETECT_COUNTRY', false);
    }
    _init();
    notifyListeners();
  }

  /// Copy of all settings, including private keys, for restore rollback.
  Map<String, dynamic> get backupSnapshot =>
      Map<String, dynamic>.from(_box.toMap());

  /// Puts back all settings saved with [snapshot] after a failed restore.
  Future<void> restoreBackupSnapshot(Map<String, dynamic> snapshot) async {
    await _box.clear();
    await _box.putAll(snapshot);
    _init();
    notifyListeners();
  }
}

bool getDarkness(int themeMode) {
  if (themeMode == 0) {
    return MediaQueryData.fromView(
              WidgetsBinding.instance.platformDispatcher.views.first,
            ).platformBrightness ==
            Brightness.dark
        ? true
        : false;
  } else if (themeMode == 2) {
    return true;
  }
  return false;
}

enum AudioQuality { high, low }

List<Map<String, String>> _languages = [
  {"name": "Afrikaans", "value": "af"},
  {"name": "Azərbaycan", "value": "az"},
  {"name": "Bahasa Indonesia", "value": "id"},
  {"name": "Bahasa Malaysia", "value": "ms"},
  {"name": "Bosanski", "value": "bs"},
  {"name": "Català", "value": "ca"},
  {"name": "Čeština", "value": "cs"},
  {"name": "Dansk", "value": "da"},
  {"name": "Deutsch", "value": "de"},
  {"name": "Eesti", "value": "et"},
  {"name": "English (India)", "value": "en-IN"},
  {"name": "English (UK)", "value": "en-GB"},
  {"name": "English (US)", "value": "en"},
  {"name": "Español (España)", "value": "es"},
  {"name": "Español (Latinoamérica)", "value": "es-419"},
  {"name": "Español (US)", "value": "es-US"},
  {"name": "Euskara", "value": "eu"},
  {"name": "Filipino", "value": "fil"},
  {"name": "Français", "value": "fr"},
  {"name": "Français (Canada)", "value": "fr-CA"},
  {"name": "Galego", "value": "gl"},
  {"name": "Hrvatski", "value": "hr"},
  {"name": "IsiZulu", "value": "zu"},
  {"name": "Íslenska", "value": "is"},
  {"name": "Italiano", "value": "it"},
  {"name": "Kiswahili", "value": "sw"},
  {"name": "Latviešu valoda", "value": "lv"},
  {"name": "Lietuvių", "value": "lt"},
  {"name": "Magyar", "value": "hu"},
  {"name": "Nederlands", "value": "nl"},
  {"name": "Norsk", "value": "no"},
  {"name": "O‘zbek", "value": "uz"},
  {"name": "Polski", "value": "pl"},
  {"name": "Português", "value": "pt-PT"},
  {"name": "Português (Brasil)", "value": "pt"},
  {"name": "Română", "value": "ro"},
  {"name": "Shqip", "value": "sq"},
  {"name": "Slovenčina", "value": "sk"},
  {"name": "Slovenščina", "value": "sl"},
  {"name": "Srpski", "value": "sr-Latn"},
  {"name": "Suomi", "value": "fi"},
  {"name": "Svenska", "value": "sv"},
  {"name": "Tiếng Việt", "value": "vi"},
  {"name": "Türkçe", "value": "tr"},
  {"name": "Беларуская", "value": "be"},
  {"name": "Български", "value": "bg"},
  {"name": "Кыргызча", "value": "ky"},
  {"name": "Қазақ Тілі", "value": "kk"},
  {"name": "Македонски", "value": "mk"},
  {"name": "Монгол", "value": "mn"},
  {"name": "Русский", "value": "ru"},
  {"name": "Српски", "value": "sr"},
  {"name": "Українська", "value": "uk"},
  {"name": "Ελληνικά", "value": "el"},
  {"name": "Հայերեն", "value": "hy"},
  {"name": "עברית", "value": "iw"},
  {"name": "اردو", "value": "ur"},
  {"name": "العربية", "value": "ar"},
  {"name": "فارسی", "value": "fa"},
  {"name": "नेपाली", "value": "ne"},
  {"name": "मराठी", "value": "mr"},
  {"name": "हिन्दी", "value": "hi"},
  {"name": "অসমীয়া", "value": "as"},
  {"name": "বাংলা", "value": "bn"},
  {"name": "ਪੰਜਾਬੀ", "value": "pa"},
  {"name": "ગુજરાતી", "value": "gu"},
  {"name": "ଓଡ଼ିଆ", "value": "or"},
  {"name": "தமிழ்", "value": "ta"},
  {"name": "తెలుగు", "value": "te"},
  {"name": "ಕನ್ನಡ", "value": "kn"},
  {"name": "മലയാളം", "value": "ml"},
  {"name": "සිංහල", "value": "si"},
  {"name": "ภาษาไทย", "value": "th"},
  {"name": "ລາວ", "value": "lo"},
  {"name": "ဗမာ", "value": "my"},
  {"name": "ქართული", "value": "ka"},
  {"name": "አማርኛ", "value": "am"},
  {"name": "ខ្មែរ", "value": "km"},
  {"name": "中文 (简体)", "value": "zh-CN"},
  {"name": "中文 (繁體)", "value": "zh-TW"},
  {"name": "中文 (香港)", "value": "zh-HK"},
  {"name": "日本語", "value": "ja"},
  {"name": "한국어", "value": "ko"},
];
