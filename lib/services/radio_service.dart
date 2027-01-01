import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// A problem while talking to the Radio Browser directory.
class RadioException implements Exception {
  final String message;
  const RadioException(this.message);

  @override
  String toString() => message;
}

/// One internet radio station from Radio Browser.
class RadioStation {
  final String uuid;
  final String name;
  final String url;
  final String homepage;
  final String favicon;
  final String country;
  final String language;
  final String codec;
  final int bitrate;
  final int clickCount;
  final List<String> tags;

  const RadioStation({
    required this.uuid,
    required this.name,
    required this.url,
    this.homepage = '',
    this.favicon = '',
    this.country = '',
    this.language = '',
    this.codec = '',
    this.bitrate = 0,
    this.clickCount = 0,
    this.tags = const [],
  });

  /// Turns the station into a song map for the player.
  Map<String, dynamic> toSong() {
    final details = <String>[
      if (country.isNotEmpty) country,
      if (tags.isNotEmpty) tags.take(3).join(', '),
    ];
    return <String, dynamic>{
      'videoId': 'radio:$uuid',
      'radio': true,
      'radioUuid': uuid,
      'streamUrl': url,
      'title': name,
      'subtitle': details.isEmpty ? 'Internet radio' : details.join(' • '),
      if (favicon.isNotEmpty)
        'thumbnails': [
          {'url': favicon},
        ],
    };
  }
}

/// One choice in a station filter (a country, a genre or a language).
class RadioOption {
  final String name;
  final int stationCount;

  const RadioOption(this.name, this.stationCount);
}

/// Reads stations and filters from the Radio Browser directory.
class RadioService {
  RadioService({
    http.Client? client,
    String baseUrl = defaultBaseUrl,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl;

  static const String defaultBaseUrl = 'https://all.api.radio-browser.info';
  static const Map<String, String> headers = {'User-Agent': 'MusicJester/2.0'};
  static const int stationLimit = 60;

  final http.Client _client;
  final String _baseUrl;
  final Duration timeout;
  bool _disposed = false;

  /// Closes the HTTP client used by this service.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _client.close();
  }

  /// Finds stations for the given filters, most clicked first.
  Future<List<RadioStation>> searchStations({
    String? country,
    String? genre,
    String? language,
    String? name,
    int limit = stationLimit,
  }) async {
    final query = <String, String>{
      'hidebroken': 'true',
      'order': 'clickcount',
      'reverse': 'true',
      'limit': '$limit',
      if (country != null && country.isNotEmpty) 'country': country,
      if (genre != null && genre.isNotEmpty) 'tag': genre,
      if (language != null && language.isNotEmpty) 'language': language,
      if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
    };
    return parseStations(await _getJson('/json/stations/search', query));
  }

  Future<List<RadioOption>> fetchCountries() async {
    return parseOptions(
      await _getJson('/json/countries', {
        'order': 'stationcount',
        'reverse': 'true',
      }),
    );
  }

  Future<List<RadioOption>> fetchGenres({int limit = 200}) async {
    return parseOptions(
      await _getJson('/json/tags', {
        'order': 'stationcount',
        'reverse': 'true',
        'limit': '$limit',
      }),
    );
  }

  Future<List<RadioOption>> fetchLanguages({int limit = 120}) async {
    return parseOptions(
      await _getJson('/json/languages', {
        'order': 'stationcount',
        'reverse': 'true',
        'limit': '$limit',
      }),
    );
  }

  /// Counts a play for the station. Failures are ignored.
  Future<void> registerClick(String uuid) async {
    try {
      await _client
          .get(
            Uri.parse('$_baseUrl/json/url/${Uri.encodeComponent(uuid)}'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
  }

  Future<dynamic> _getJson(String path, Map<String, String> query) async {
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    http.Response response;
    try {
      response = await _client.get(uri, headers: headers).timeout(timeout);
    } on TimeoutException {
      throw const RadioException(
        'The radio directory took too long to answer.',
      );
    } catch (_) {
      throw const RadioException(
        'Could not reach the radio directory. Check your connection.',
      );
    }
    if (response.statusCode != 200) {
      throw RadioException(
        'The radio directory returned an error (${response.statusCode}).',
      );
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw const RadioException('The radio directory sent unreadable data.');
    }
  }

  /// Reads the station list from a Radio Browser answer.
  static List<RadioStation> parseStations(dynamic json) {
    if (json is! List) {
      throw const RadioException('The radio directory sent unreadable data.');
    }
    final stations = <RadioStation>[];
    for (final raw in json) {
      if (raw is! Map) continue;
      final uuid = raw['stationuuid']?.toString().trim() ?? '';
      final name = raw['name']?.toString().trim() ?? '';
      final resolved = raw['url_resolved']?.toString().trim() ?? '';
      final plain = raw['url']?.toString().trim() ?? '';
      final url = _isHttpUrl(resolved)
          ? resolved
          : (_isHttpUrl(plain) ? plain : '');
      if (uuid.isEmpty || name.isEmpty || url.isEmpty) continue;
      final tags = (raw['tags']?.toString() ?? '')
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toList();
      stations.add(
        RadioStation(
          uuid: uuid,
          name: name,
          url: url,
          homepage: _httpUrlOrEmpty(raw['homepage']),
          favicon: _httpUrlOrEmpty(raw['favicon']),
          country: raw['country']?.toString().trim() ?? '',
          language: raw['language']?.toString().trim() ?? '',
          codec: raw['codec']?.toString().trim() ?? '',
          bitrate: int.tryParse('${raw['bitrate'] ?? 0}') ?? 0,
          clickCount: int.tryParse('${raw['clickcount'] ?? 0}') ?? 0,
          tags: tags,
        ),
      );
    }
    return stations;
  }

  static bool _isHttpUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  static String _httpUrlOrEmpty(Object? raw) {
    final value = raw?.toString().trim() ?? '';
    return _isHttpUrl(value) ? value : '';
  }

  /// Reads a country, genre or language list from a Radio Browser answer.
  static List<RadioOption> parseOptions(dynamic json) {
    if (json is! List) {
      throw const RadioException('The radio directory sent unreadable data.');
    }
    final options = <RadioOption>[];
    for (final raw in json) {
      if (raw is! Map) continue;
      final name = raw['name']?.toString().trim() ?? '';
      final count = int.tryParse('${raw['stationcount'] ?? 0}') ?? 0;
      if (name.isEmpty || count <= 0) continue;
      options.add(RadioOption(name, count));
    }
    options.sort((a, b) => b.stationCount.compareTo(a.stationCount));
    return options;
  }
}
