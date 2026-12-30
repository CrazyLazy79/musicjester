import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/local_music_service.dart';
import 'package:gyawun/services/network_status.dart';
import 'package:gyawun/services/remote_music_service.dart';
import 'package:yt_music/ytmusic.dart';

/// Shown in a section when the device is offline and the source was skipped.
const String offlineSkippedMessage = 'Skipped while offline.';

/// Libraries and services that the unified search can use.
enum SearchSource {
  local('Local files'),
  downloads('Downloads'),
  streaming('Streaming'),
  remote('Remote servers');

  final String label;
  const SearchSource(this.label);
}

/// Which source section the results show.
enum SearchSourceFilter {
  all('All sources'),
  local('Local files'),
  downloads('Downloads'),
  streaming('Streaming'),
  remote('Remote servers');

  final String label;
  const SearchSourceFilter(this.label);

  SearchSource? get source => switch (this) {
    SearchSourceFilter.all => null,
    SearchSourceFilter.local => SearchSource.local,
    SearchSourceFilter.downloads => SearchSource.downloads,
    SearchSourceFilter.streaming => SearchSource.streaming,
    SearchSourceFilter.remote => SearchSource.remote,
  };
}

/// The kind of result to show.
enum SearchTypeFilter {
  all('All types'),
  songs('Songs'),
  videos('Videos'),
  downloaded('Downloaded');

  final String label;
  const SearchTypeFilter(this.label);
}

/// The length of result to show.
enum SearchDurationFilter {
  any('Any length'),
  under3('Under 3 min'),
  from3to10('3-10 min'),
  over10('Over 10 min');

  final String label;
  const SearchDurationFilter(this.label);

  bool matches(int? seconds) {
    if (this == SearchDurationFilter.any) return true;
    if (seconds == null || seconds <= 0) return false;
    return switch (this) {
      SearchDurationFilter.under3 => seconds < 180,
      SearchDurationFilter.from3to10 => seconds >= 180 && seconds <= 600,
      SearchDurationFilter.over10 => seconds > 600,
      SearchDurationFilter.any => true,
    };
  }
}

/// Reads a song duration in seconds from common song map fields.
int? searchDurationSeconds(Map song) {
  for (final key in const [
    'duration_seconds',
    'durationSeconds',
    'lengthSeconds',
  ]) {
    final value = _parseSeconds(song[key]);
    if (value != null) return value;
  }
  for (final key in const ['durationMs', 'duration_ms']) {
    final raw = song[key];
    final ms = raw is num ? raw.toInt() : int.tryParse('${raw ?? ''}');
    if (ms != null && ms > 0) return (ms / 1000).round();
  }
  for (final key in const ['duration', 'length']) {
    final raw = song[key];
    if (raw is Duration) {
      if (raw.inSeconds > 0) return raw.inSeconds;
      continue;
    }
    final value = _parseSeconds(raw);
    if (value != null) return value;
  }
  return null;
}

int? _parseSeconds(Object? raw) {
  if (raw is num) {
    final value = raw.toInt();
    return value > 0 ? value : null;
  }
  if (raw is! String) return null;
  final text = raw.trim();
  if (text.isEmpty) return null;
  if (text.contains(':')) {
    final parts = text.split(':');
    if (parts.length > 3) return null;
    var total = 0;
    for (final part in parts) {
      final value = int.tryParse(part.trim());
      if (value == null || value < 0) return null;
      total = total * 60 + value;
    }
    return total > 0 ? total : null;
  }
  final value = int.tryParse(text);
  return value != null && value > 0 ? value : null;
}

/// Checks one result against the type and duration filters.
bool matchesSearchFilters(
  Map item, {
  SearchSource source = SearchSource.streaming,
  SearchTypeFilter type = SearchTypeFilter.all,
  SearchDurationFilter duration = SearchDurationFilter.any,
  Set<String> downloadedIds = const {},
}) {
  final kind = item['type']?.toString().toUpperCase();
  final id = item['videoId']?.toString() ?? '';
  final isDownloaded =
      source == SearchSource.downloads ||
      (id.isNotEmpty && downloadedIds.contains(id));
  final matchesType = switch (type) {
    SearchTypeFilter.all => true,
    SearchTypeFilter.songs => kind != 'VIDEO',
    SearchTypeFilter.videos => kind == 'VIDEO',
    SearchTypeFilter.downloaded => isDownloaded,
  };
  if (!matchesType) return false;
  return duration.matches(searchDurationSeconds(item));
}

/// Filters one source's results by type and duration.
List<Map<String, dynamic>> filterSearchItems(
  Iterable<Map<String, dynamic>> items, {
  required SearchSource source,
  SearchSourceFilter sourceFilter = SearchSourceFilter.all,
  SearchTypeFilter type = SearchTypeFilter.all,
  SearchDurationFilter duration = SearchDurationFilter.any,
  Set<String> downloadedIds = const {},
}) {
  if (sourceFilter.source != null && sourceFilter.source != source) {
    return const [];
  }
  return items
      .where(
        (item) => matchesSearchFilters(
          item,
          source: source,
          type: type,
          duration: duration,
          downloadedIds: downloadedIds,
        ),
      )
      .toList();
}

/// Applies the result filters and keeps errors and skipped sources.
UnifiedSearchResults filterUnifiedSearchResults(
  UnifiedSearchResults results, {
  SearchSourceFilter sourceFilter = SearchSourceFilter.all,
  SearchTypeFilter typeFilter = SearchTypeFilter.all,
  SearchDurationFilter durationFilter = SearchDurationFilter.any,
  Set<String> downloadedIds = const {},
}) {
  final filtered = <SearchSource, List<Map<String, dynamic>>>{};
  for (final entry in results.results.entries) {
    filtered[entry.key] = filterSearchItems(
      entry.value,
      source: entry.key,
      sourceFilter: sourceFilter,
      type: typeFilter,
      duration: durationFilter,
      downloadedIds: downloadedIds,
    );
  }
  return UnifiedSearchResults(
    results: filtered,
    errors: results.errors,
    skipped: results.skipped,
  );
}

/// The songs and error messages from one unified search.
class UnifiedSearchResults {
  final Map<SearchSource, List<Map<String, dynamic>>> results;
  final Map<SearchSource, String> errors;
  final Set<SearchSource> skipped;

  const UnifiedSearchResults({
    required this.results,
    required this.errors,
    this.skipped = const {},
  });

  static const empty = UnifiedSearchResults(results: {}, errors: {});

  List<Map<String, dynamic>> itemsFor(SearchSource source) =>
      results[source] ?? const [];

  String? errorFor(SearchSource source) => errors[source];

  bool isSkipped(SearchSource source) => skipped.contains(source);
}

/// Finds songs whose title, artist, album or subtitle contains every word
/// of [query]. Title matches come first. A blank query returns no songs.
List<Map<String, dynamic>> filterSongsByQuery(
  List songs,
  String query, {
  int limit = 25,
}) {
  final text = query.trim().toLowerCase();
  if (text.isEmpty || limit <= 0) return [];
  final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  final candidates = songs
      .whereType<Map>()
      .map((song) => Map<String, dynamic>.from(song))
      .toList();
  final matches = <({int index, int score, Map<String, dynamic> song})>[];
  for (var i = 0; i < candidates.length; i++) {
    final song = candidates[i];
    final title = (song['title']?.toString() ?? '').toLowerCase();
    final searchable = [
      title,
      _artistsText(song),
      _albumText(song),
      song['artist']?.toString() ?? '',
      song['artistName']?.toString() ?? '',
      song['albumName']?.toString() ?? '',
      song['subtitle']?.toString() ?? '',
    ].join(' ').toLowerCase();
    if (!words.every(searchable.contains)) continue;
    var score = 0;
    if (title == text) {
      score = 100;
    } else if (title.startsWith(text)) {
      score = 80;
    } else if (title.contains(text)) {
      score = 60;
    } else if (searchable.contains(text)) {
      score = 40;
    } else {
      score = 10;
    }
    score += words.where(title.contains).length * 5;
    matches.add((index: i, score: score, song: song));
  }
  matches.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.index.compareTo(b.index);
  });
  return matches.take(limit).map((match) => match.song).toList();
}

/// Pulls the playable songs out of a YouTube Music search feed.
List<Map<String, dynamic>> songsFromYouTubeSearch(Map feed, {int limit = 20}) {
  final songs = <Map<String, dynamic>>[];
  final sections = feed['sections'];
  if (sections is! List) return songs;
  for (final section in sections) {
    if (section is! Map) continue;
    final contents = section['contents'];
    if (contents is! List) continue;
    for (final item in contents) {
      if (item is! Map || item['videoId'] == null) continue;
      songs.add(Map<String, dynamic>.from(item));
      if (songs.length >= limit) return songs;
    }
  }
  return songs;
}

String _artistsText(Map song) {
  final artists = song['artists'];
  if (artists is List) {
    return artists
        .map((artist) => artist is Map ? artist['name'] : artist)
        .where((name) => name != null)
        .join(' ');
  }
  return '';
}

String _albumText(Map song) {
  final album = song['album'];
  if (album is Map) return album['name']?.toString() ?? '';
  return '';
}

String _normalizeText(Object? value) {
  return (value?.toString() ?? '').trim().toLowerCase().replaceAll(
    RegExp(r'\s+'),
    ' ',
  );
}

String _songArtist(Map song) {
  for (final key in const ['artist', 'artistName']) {
    final value = _normalizeText(song[key]);
    if (value.isNotEmpty) return value;
  }
  final artists = song['artists'];
  if (artists is List) {
    final names = artists
        .map((artist) => artist is Map ? artist['name'] : artist)
        .map(_normalizeText)
        .where((name) => name.isNotEmpty)
        .join(', ');
    if (names.isNotEmpty) return names;
  }
  final subtitle = song['subtitle'];
  if (subtitle is String) {
    final first = _normalizeText(subtitle.split('•').first);
    if (first.isNotEmpty && first != 'unknown artist') return first;
  }
  return '';
}

String _songAlbum(Map song) {
  final direct = _normalizeText(song['albumName']);
  if (direct.isNotEmpty) return direct;
  final album = song['album'];
  if (album is Map) return _normalizeText(album['name']);
  return _normalizeText(album);
}

Set<String> _songPaths(Map song) {
  final paths = <String>{};
  for (final key in const ['filePath', 'path']) {
    final path = _normalizeText(song[key]);
    if (path.isNotEmpty) paths.add(path);
  }
  return paths;
}

bool _sameSong(Map local, Map download) {
  final localPaths = _songPaths(local);
  final downloadPaths = _songPaths(download);
  if (localPaths.isNotEmpty &&
      downloadPaths.isNotEmpty &&
      localPaths.any(downloadPaths.contains)) {
    return true;
  }
  final localTitle = _normalizeText(local['title']);
  final downloadTitle = _normalizeText(download['title']);
  if (localTitle.isEmpty || localTitle != downloadTitle) return false;
  final localArtist = _songArtist(local);
  final downloadArtist = _songArtist(download);
  if (localArtist.isNotEmpty &&
      downloadArtist.isNotEmpty &&
      localArtist != downloadArtist) {
    return false;
  }
  if (localArtist.isEmpty && downloadArtist.isEmpty) {
    final localAlbum = _songAlbum(local);
    final downloadAlbum = _songAlbum(download);
    if (localAlbum.isNotEmpty &&
        downloadAlbum.isNotEmpty &&
        localAlbum != downloadAlbum) {
      return false;
    }
  }
  return true;
}

/// Removes local file results that are the same song as a downloaded result.
/// The downloaded entry stays because it is always playable offline.
List<Map<String, dynamic>> deduplicateLocalSongs(
  List<Map<String, dynamic>> localSongs,
  List<Map<String, dynamic>> downloadedSongs,
) {
  if (localSongs.isEmpty || downloadedSongs.isEmpty) return localSongs;
  return localSongs
      .where(
        (local) =>
            !downloadedSongs.any((download) => _sameSong(local, download)),
      )
      .toList();
}

typedef UnifiedSearchCallback =
    Future<List<Map<String, dynamic>>> Function(String query);

/// Searches several Music Jester sources at the same time.
///
/// Each source runs on its own. A failure in one source does not stop the
/// others; it is saved in [UnifiedSearchResults.errors] for that source.
class UnifiedSearchService {
  const UnifiedSearchService({
    this.localSearch,
    this.downloadsSearch,
    this.streamingSearch,
    this.remoteSearch,
    this.offlineCheck,
  });

  final UnifiedSearchCallback? localSearch;
  final UnifiedSearchCallback? downloadsSearch;
  final UnifiedSearchCallback? streamingSearch;
  final UnifiedSearchCallback? remoteSearch;
  final Future<bool> Function()? offlineCheck;

  /// Uses the app's local library, downloads, YouTube Music and the connected
  /// remote server when they are registered.
  factory UnifiedSearchService.fromApp() {
    return UnifiedSearchService(
      localSearch: (query) async {
        if (!GetIt.I.isRegistered<LocalMusicService>()) return const [];
        return filterSongsByQuery(GetIt.I<LocalMusicService>().songs, query);
      },
      downloadsSearch: (query) async {
        if (!GetIt.I.isRegistered<DownloadManager>()) return const [];
        final songs =
            GetIt.I<DownloadManager>().getDownloadedSongs(null) ?? const [];
        return filterSongsByQuery(songs, query);
      },
      streamingSearch: (query) async {
        if (!GetIt.I.isRegistered<YTMusic>()) return const [];
        final feed = await GetIt.I<YTMusic>().search(
          query,
          filter: 'songs',
          limit: 20,
        );
        return songsFromYouTubeSearch(feed);
      },
      remoteSearch: (query) async {
        if (!GetIt.I.isRegistered<RemoteMusicService>()) return const [];
        final service = GetIt.I<RemoteMusicService>();
        if (!service.isLoggedIn) return const [];
        final tracks = await service.searchTracks(query);
        return tracks.map(service.trackToSong).toList();
      },
    );
  }

  Future<UnifiedSearchResults> search(
    String query, {
    Set<SearchSource>? enabled,
  }) async {
    final term = query.trim();
    final active = enabled ?? SearchSource.values.toSet();
    if (term.isEmpty || active.isEmpty) return UnifiedSearchResults.empty;

    final results = <SearchSource, List<Map<String, dynamic>>>{};
    final errors = <SearchSource, String>{};
    final skipped = <SearchSource>{};
    final offline = await (offlineCheck ?? NetworkStatus.isOffline)();

    Future<void> run(
      SearchSource source,
      UnifiedSearchCallback? callback,
    ) async {
      if (!active.contains(source)) return;
      if (offline &&
          (source == SearchSource.streaming || source == SearchSource.remote)) {
        skipped.add(source);
        results[source] = const [];
        return;
      }
      if (callback == null) {
        results[source] = const [];
        return;
      }
      try {
        final items = await callback(term);
        results[source] = items
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      } catch (_) {
        results[source] = const [];
        errors[source] = 'Could not search ${source.label.toLowerCase()}.';
      }
    }

    await Future.wait([
      run(SearchSource.local, localSearch),
      run(SearchSource.downloads, downloadsSearch),
      run(SearchSource.streaming, streamingSearch),
      run(SearchSource.remote, remoteSearch),
    ]);

    if (results.containsKey(SearchSource.local) &&
        results.containsKey(SearchSource.downloads)) {
      results[SearchSource.local] = deduplicateLocalSongs(
        results[SearchSource.local] ?? const [],
        results[SearchSource.downloads] ?? const [],
      );
    }

    return UnifiedSearchResults(
      results: results,
      errors: errors,
      skipped: skipped,
    );
  }
}
