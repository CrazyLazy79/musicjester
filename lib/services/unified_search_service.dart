import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/local_music_service.dart';
import 'package:gyawun/services/network_status.dart';
import 'package:gyawun/services/remote_music_service.dart';
import 'package:yt_music/ytmusic.dart';

import '../utils/song_identity.dart';

export 'song_search_index.dart'
    show SongSearchIndex, filterSongsByQuery;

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
  artists('Artists'),
  albums('Albums'),
  videos('Videos'),
  downloaded('Downloaded');

  final String label;
  const SearchTypeFilter(this.label);
}

/// True when [item] has a video id and can be played.
bool isPlayableSearchResult(Map item) =>
    (item['videoId']?.toString() ?? '').isNotEmpty;

bool _isBrowseKind(String? kind) =>
    kind == 'ARTIST' ||
    kind == 'PROFILE' ||
    kind == 'ALBUM' ||
    kind == 'PLAYLIST';

bool _isSingleRelease(Map item) {
  if (item['type']?.toString().toUpperCase() == 'SINGLE') return true;
  final subtitle = item['subtitle']?.toString() ?? '';
  if (subtitle.isEmpty) return false;
  return subtitle.split('•').first.trim().toLowerCase() == 'single';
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
    'lengthText',
    'durationText',
    'duration_text',
    'length_text',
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
  final subtitle = song['subtitle'];
  if (subtitle is String) {
    for (final part in subtitle.split('•').reversed) {
      final text = part.trim();
      if (!text.contains(':')) continue;
      final value = _parseSeconds(text);
      if (value != null) return value;
    }
    final match = RegExp(
      r'(\d{1,2}:\d{2}(?::\d{2})?)\s*$',
    ).firstMatch(subtitle);
    if (match != null) return _parseSeconds(match.group(1));
  }
  return null;
}

int? _parseSeconds(Object? raw) {
  if (raw is num) {
    final value = raw.toInt();
    return value > 0 ? value : null;
  }
  if (raw is Map) {
    for (final key in const ['simpleText', 'text', 'label']) {
      final value = _parseSeconds(raw[key]);
      if (value != null) return value;
    }
    final runs = raw['runs'];
    if (runs is List) {
      final text = runs
          .map((run) => run is Map ? run['text']?.toString() ?? '' : '')
          .join();
      return _parseSeconds(text);
    }
    return null;
  }
  if (raw is! String) return null;
  final text = raw.trim();
  if (text.isEmpty) return null;
  final iso = RegExp(
    r'^PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$',
    caseSensitive: false,
  ).firstMatch(text);
  if (iso != null && iso.group(0) != 'PT') {
    final hours = int.tryParse(iso.group(1) ?? '0') ?? 0;
    final minutes = int.tryParse(iso.group(2) ?? '0') ?? 0;
    final seconds = int.tryParse(iso.group(3) ?? '0') ?? 0;
    final total = hours * 3600 + minutes * 60 + seconds;
    return total > 0 ? total : null;
  }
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
    SearchTypeFilter.songs => kind != 'VIDEO' && !_isBrowseKind(kind),
    SearchTypeFilter.artists => kind == 'ARTIST' || kind == 'PROFILE',
    SearchTypeFilter.albums => kind == 'ALBUM' && !_isSingleRelease(item),
    SearchTypeFilter.videos => kind == 'VIDEO',
    SearchTypeFilter.downloaded => isDownloaded && !_isBrowseKind(kind),
  };
  if (!matchesType) return false;
  // Artists and albums have no length, so a length filter does not apply.
  if (_isBrowseKind(kind)) return true;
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
    pending: results.pending,
  );
}

/// The songs and error messages from one unified search.
class UnifiedSearchResults {
  final Map<SearchSource, List<Map<String, dynamic>>> results;
  final Map<SearchSource, String> errors;
  final Set<SearchSource> skipped;
  final Set<SearchSource> pending;

  const UnifiedSearchResults({
    required this.results,
    required this.errors,
    this.skipped = const {},
    this.pending = const {},
  });

  static const empty = UnifiedSearchResults(results: {}, errors: {});

  List<Map<String, dynamic>> itemsFor(SearchSource source) =>
      results[source] ?? const [];

  String? errorFor(SearchSource source) => errors[source];

  bool isSkipped(SearchSource source) => skipped.contains(source);

  bool isPending(SearchSource source) => pending.contains(source);
}

List<Map<String, dynamic>> _itemsFromYouTubeSearch(
  Map feed, {
  int limit = 20,
  String? defaultType,
}) {
  final items = <Map<String, dynamic>>[];
  final sections = feed['sections'];
  if (sections is! List) return items;
  for (final section in sections) {
    if (section is! Map) continue;
    final contents = section['contents'];
    if (contents is! List) continue;
    for (final item in contents) {
      if (item is! Map || item['videoId'] == null) continue;
      final song = Map<String, dynamic>.from(item);
      if ((song['type']?.toString() ?? '').isEmpty && defaultType != null) {
        song['type'] = defaultType;
      }
      items.add(song);
      if (items.length >= limit) return items;
    }
  }
  return items;
}

/// Pulls the playable songs out of a YouTube Music search feed.
List<Map<String, dynamic>> songsFromYouTubeSearch(Map feed, {int limit = 20}) {
  return _itemsFromYouTubeSearch(feed, limit: limit, defaultType: 'SONG');
}

/// Pulls playable video results out of a YouTube Music search feed.
List<Map<String, dynamic>> videosFromYouTubeSearch(Map feed, {int limit = 20}) {
  return _itemsFromYouTubeSearch(feed, limit: limit, defaultType: 'VIDEO');
}

List<Map<String, dynamic>> _browseItemsFromYouTubeSearch(
  Map feed, {
  required Set<String> kinds,
  required String defaultKind,
  int limit = 20,
}) {
  final items = <Map<String, dynamic>>[];
  final sections = feed['sections'];
  if (sections is! List) return items;
  for (final section in sections) {
    if (section is! Map) continue;
    final contents = section['contents'];
    if (contents is! List) continue;
    for (final item in contents) {
      if (item is! Map) continue;
      final endpoint = item['endpoint'];
      if (endpoint is! Map || endpoint.isEmpty) continue;
      final rawType = item['type']?.toString().toUpperCase() ?? '';
      final type = rawType.isEmpty ? defaultKind : rawType;
      if (!kinds.contains(type)) continue;
      final browse = Map<String, dynamic>.from(item);
      browse['type'] = type;
      items.add(browse);
      if (items.length >= limit) return items;
    }
  }
  return items;
}

/// Pulls artist results out of a YouTube Music search feed.
List<Map<String, dynamic>> artistsFromYouTubeSearch(
  Map feed, {
  int limit = 20,
}) {
  return _browseItemsFromYouTubeSearch(
    feed,
    kinds: const {'ARTIST', 'PROFILE'},
    defaultKind: 'ARTIST',
    limit: limit,
  );
}

/// Pulls album results out of a YouTube Music search feed.
List<Map<String, dynamic>> albumsFromYouTubeSearch(Map feed, {int limit = 20}) {
  return _browseItemsFromYouTubeSearch(
    feed,
    kinds: const {'ALBUM'},
    defaultKind: 'ALBUM',
    limit: limit,
  );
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

Set<String> _songPaths(Map song) {
  final paths = <String>{};
  for (final key in const ['filePath', 'path']) {
    final path = _normalizeText(song[key]);
    if (path.isNotEmpty) paths.add(path);
  }
  return paths;
}

bool _sameSong(Map local, Map download) {
  final localId = songIdentity(local);
  final downloadId = songIdentity(download);
  if (localId != null && downloadId != null && localId == downloadId) {
    return true;
  }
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
  // A title alone is not enough. A local file with no artist tag must stay
  // visible even when a download has the same title.
  if (localArtist.isEmpty || downloadArtist.isEmpty) return false;
  return localArtist == downloadArtist;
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

typedef UnifiedTypedSearchCallback =
    Future<List<Map<String, dynamic>>> Function(
      String query,
      SearchTypeFilter type,
    );

/// Lets a caller stop a running search when it starts a newer one.
class SearchCancelToken {
  bool _cancelled = false;
  final List<void Function()> _listeners = [];

  bool get isCancelled => _cancelled;

  void onCancel(void Function() listener) {
    if (_cancelled) {
      listener();
      return;
    }
    _listeners.add(listener);
  }

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    final listeners = List<void Function()>.of(_listeners);
    _listeners.clear();
    for (final listener in listeners) {
      listener();
    }
  }
}

const Map<SearchTypeFilter, Set<String>> _youTubeFiltersByType = {
  SearchTypeFilter.all: {'songs', 'videos', 'artists', 'albums'},
  SearchTypeFilter.songs: {'songs'},
  SearchTypeFilter.artists: {'artists'},
  SearchTypeFilter.albums: {'albums'},
  SearchTypeFilter.videos: {'videos'},
  SearchTypeFilter.downloaded: {'songs', 'videos'},
};

/// The YouTube Music search filters needed for [type].
Set<String> youTubeSearchFiltersFor(SearchTypeFilter type) =>
    Set<String>.unmodifiable(_youTubeFiltersByType[type] ?? const {'songs'});

class _SearchCancelled implements Exception {
  const _SearchCancelled();
}

Future<List<Map<String, dynamic>>> _awaitSearchSource(
  Future<List<Map<String, dynamic>>> future,
  SearchCancelToken? cancelToken,
  Duration timeout,
) {
  if (cancelToken == null) return future.timeout(timeout);
  if (cancelToken.isCancelled) {
    future.ignore();
    return Future.error(const _SearchCancelled());
  }
  final completer = Completer<List<Map<String, dynamic>>>();
  future.then(
    (value) {
      if (!completer.isCompleted) completer.complete(value);
    },
    onError: (Object error, StackTrace stackTrace) {
      if (!completer.isCompleted) completer.completeError(error, stackTrace);
    },
  );
  cancelToken.onCancel(() {
    if (!completer.isCompleted) {
      completer.completeError(const _SearchCancelled());
    }
  });
  final timer = Timer(timeout, () {
    if (!completer.isCompleted) {
      completer.completeError(
        TimeoutException('Search source timed out.', timeout),
      );
    }
  });
  return completer.future.whenComplete(timer.cancel);
}

Future<({List<Map<String, dynamic>> items, Object? error})>
_searchYouTubeFilter(
  YTMusic yt,
  String query, {
  required String filter,
  required List<Map<String, dynamic>> Function(Map feed) fromFeed,
}) async {
  try {
    final feed = await yt.search(query, filter: filter, limit: 20);
    return (items: fromFeed(feed), error: null);
  } catch (error) {
    return (items: const <Map<String, dynamic>>[], error: error);
  }
}

Future<List<Map<String, dynamic>>> _searchStreaming(
  YTMusic yt,
  String query,
  SearchTypeFilter type,
) async {
  final filters = _youTubeFiltersByType[type] ?? const {'songs'};
  final found = await Future.wait([
    if (filters.contains('songs'))
      _searchYouTubeFilter(
        yt,
        query,
        filter: 'songs',
        fromFeed: songsFromYouTubeSearch,
      ),
    if (filters.contains('videos'))
      _searchYouTubeFilter(
        yt,
        query,
        filter: 'videos',
        fromFeed: videosFromYouTubeSearch,
      ),
    if (filters.contains('artists'))
      _searchYouTubeFilter(
        yt,
        query,
        filter: 'artists',
        fromFeed: artistsFromYouTubeSearch,
      ),
    if (filters.contains('albums'))
      _searchYouTubeFilter(
        yt,
        query,
        filter: 'albums',
        fromFeed: albumsFromYouTubeSearch,
      ),
  ]);
  final items = <Map<String, dynamic>>[];
  Object? firstError;
  for (final result in found) {
    if (result.error != null) firstError ??= result.error;
    items.addAll(result.items);
  }
  if (items.isEmpty && firstError != null) throw firstError;
  final seen = <String>{};
  final deduped = <Map<String, dynamic>>[];
  for (final item in items) {
    final id = item['videoId']?.toString() ?? '';
    final key = id.isNotEmpty
        ? 'video:$id'
        : () {
            final endpoint = item['endpoint'];
            if (endpoint is Map) {
              return '${item['type']}:${endpoint['browseId'] ?? ''}:${endpoint['params'] ?? ''}';
            }
            return '${item['type']}:${item['title']}';
          }();
    if (seen.add(key)) deduped.add(item);
  }
  return deduped;
}

/// Searches several Music Jester sources at the same time.
///
/// Each source runs on its own. A failure in one source does not stop the
/// others; it is saved in [UnifiedSearchResults.errors] for that source.
/// [onUpdate] receives a new result set after each source finishes.
class UnifiedSearchService {
  const UnifiedSearchService({
    this.localSearch,
    this.downloadsSearch,
    this.streamingSearch,
    this.streamingTypeSearch,
    this.remoteSearch,
    this.offlineCheck,
    this.sourceTimeout = const Duration(seconds: 8),
  });

  final UnifiedSearchCallback? localSearch;
  final UnifiedSearchCallback? downloadsSearch;
  final UnifiedSearchCallback? streamingSearch;
  final UnifiedTypedSearchCallback? streamingTypeSearch;
  final UnifiedSearchCallback? remoteSearch;
  final Future<bool> Function()? offlineCheck;
  final Duration sourceTimeout;

  /// Uses the app's local library, downloads, YouTube Music and the connected
  /// remote server when they are registered.
  factory UnifiedSearchService.fromApp() {
    return UnifiedSearchService(
      localSearch: (query) async {
        if (!GetIt.I.isRegistered<LocalMusicService>()) return const [];
        return GetIt.I<LocalMusicService>().searchSongs(query);
      },
      downloadsSearch: (query) async {
        if (!GetIt.I.isRegistered<DownloadManager>()) return const [];
        return GetIt.I<DownloadManager>().searchDownloadedSongs(query);
      },
      streamingTypeSearch: (query, type) async {
        if (!GetIt.I.isRegistered<YTMusic>()) return const [];
        return _searchStreaming(GetIt.I<YTMusic>(), query, type);
      },
      streamingSearch: (query) async {
        if (!GetIt.I.isRegistered<YTMusic>()) return const [];
        return _searchStreaming(
          GetIt.I<YTMusic>(),
          query,
          SearchTypeFilter.all,
        );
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
    SearchTypeFilter type = SearchTypeFilter.all,
    SearchCancelToken? cancelToken,
    void Function(UnifiedSearchResults partial)? onUpdate,
  }) async {
    final term = query.trim();
    final active = enabled ?? SearchSource.values.toSet();
    if (term.isEmpty || active.isEmpty) return UnifiedSearchResults.empty;

    final results = <SearchSource, List<Map<String, dynamic>>>{};
    final errors = <SearchSource, String>{};
    final skipped = <SearchSource>{};
    final pending = <SearchSource>{};
    UnifiedSearchResults? lastSnapshot;

    UnifiedSearchResults snapshot() {
      final visible = <SearchSource, List<Map<String, dynamic>>>{
        for (final entry in results.entries) entry.key: entry.value,
      };
      if (visible.containsKey(SearchSource.local) &&
          visible.containsKey(SearchSource.downloads)) {
        visible[SearchSource.local] = deduplicateLocalSongs(
          visible[SearchSource.local] ?? const [],
          visible[SearchSource.downloads] ?? const [],
        );
      }
      return UnifiedSearchResults(
        results: visible,
        errors: Map<SearchSource, String>.from(errors),
        skipped: Set<SearchSource>.from(skipped),
        pending: Set<SearchSource>.from(pending),
      );
    }

    void publish() {
      if (cancelToken?.isCancelled == true) return;
      final current = snapshot();
      lastSnapshot = current;
      onUpdate?.call(current);
    }

    final offline = await (offlineCheck ?? NetworkStatus.isOffline)();
    if (cancelToken?.isCancelled == true) return snapshot();

    final sources = <(SearchSource, UnifiedSearchCallback?)>[
      (SearchSource.local, localSearch),
      (SearchSource.downloads, downloadsSearch),
      (SearchSource.streaming, streamingSearch),
      (SearchSource.remote, remoteSearch),
    ];

    bool hasCallback(SearchSource source, UnifiedSearchCallback? callback) {
      if (source == SearchSource.streaming) {
        return streamingTypeSearch != null || callback != null;
      }
      return callback != null;
    }

    final runnable = <(SearchSource, UnifiedSearchCallback?)>[];
    for (final item in sources) {
      final source = item.$1;
      if (!active.contains(source)) continue;
      final skipOffline =
          offline &&
          (source == SearchSource.streaming ||
              source == SearchSource.remote);
      if (skipOffline) {
        skipped.add(source);
        results[source] = const [];
        continue;
      }
      if (!hasCallback(source, item.$2)) {
        results[source] = const [];
        continue;
      }
      pending.add(source);
      runnable.add(item);
    }

    Future<void> run(
      SearchSource source,
      UnifiedSearchCallback? callback,
    ) async {
      try {
        final future = source == SearchSource.streaming &&
                streamingTypeSearch != null
            ? streamingTypeSearch!(term, type)
            : callback!(term);
        final items = await _awaitSearchSource(
          future,
          cancelToken,
          sourceTimeout,
        );
        if (cancelToken?.isCancelled == true) return;
        results[source] = items
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      } on _SearchCancelled {
        return;
      } catch (_) {
        if (cancelToken?.isCancelled == true) return;
        results[source] = const [];
        errors[source] = 'Could not search ${source.label.toLowerCase()}.';
      }
      if (cancelToken?.isCancelled == true) return;
      pending.remove(source);
      publish();
    }

    await Future.wait([
      for (final item in runnable) run(item.$1, item.$2),
    ]);
    if (cancelToken?.isCancelled == true) return snapshot();
    return lastSnapshot ?? snapshot();
  }
}
