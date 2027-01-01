import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/services/network_status.dart';
import 'package:gyawun/screens/search/cubit/search_cubit.dart';
import 'package:gyawun/screens/search/search_page.dart';
import 'package:gyawun/services/unified_search_service.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/history_manager.dart';
import 'package:gyawun/services/local_music_service.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:yt_music/yt_music.dart';

class _FakeYTMusic extends YTMusic {
  _FakeYTMusic()
    : super(
        config: YTConfig(
          visitorData: 'v',
          language: 'en',
          location: 'US',
          apiKey: 'k',
          clientName: 'WEB_REMIX',
          clientVersion: '1',
        ),
      );

  Map<String, dynamic>? streamingSong;
  Map<String, dynamic>? streamingVideo;
  Map<String, dynamic>? streamingArtist;
  Map<String, dynamic>? streamingAlbum;
  final List<String?> searchFilters = [];
  int searchCalls = 0;
  Completer<void>? searchGate;

  @override
  Future<List<Map<String, dynamic>>> getSearchSuggestions(
    String query, {
    bool detailedRuns = false,
  }) async => [];

  @override
  Future<Map<String, dynamic>> search(
    String query, {
    String? filter,
    String? scope,
    int limit = 30,
    bool ignoreSpelling = false,
    String additionalParams = '',
    Map<String, dynamic>? endpoint,
  }) async {
    final gate = searchGate;
    if (gate != null) await gate.future;
    searchCalls++;
    searchFilters.add(filter);
    final item = switch (filter) {
      'videos' => streamingVideo ?? streamingSong,
      'artists' => streamingArtist,
      'albums' => streamingAlbum,
      _ => streamingSong,
    };
    return {
      'sections': [
        if (item != null)
          {
            'contents': [item],
          },
      ],
    };
  }
}

class _FakeLocalMusicService extends ChangeNotifier
    implements LocalMusicService {
  _FakeLocalMusicService(this.songs);

  @override
  final List<Map<String, dynamic>> songs;

  @override
  List<Map<String, dynamic>> searchSongs(String query, {int limit = 25}) =>
      filterSongsByQuery(songs, query, limit: limit);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDownloadManager implements DownloadManager {
  final List<Map<String, dynamic>> downloadedSongs = [];
  final Set<String> downloadedIds = {};
  final List<Map<String, dynamic>> downloadCalls = [];
  final List<Map<String, dynamic>> resumeCalls = [];
  final Map<String, Map> entries = {};
  DownloadDuplicate? duplicate;

  @override
  final ValueNotifier<List<Map>> downloadsNotifier = ValueNotifier([]);

  @override
  Map? getDownload(String songId) =>
      entries[songId] ??
      (downloadedIds.contains(songId)
          ? {'videoId': songId, 'status': 'DOWNLOADED'}
          : null);

  @override
  List? getDownloadedSongs(String? playlistId) => downloadedSongs;

  @override
  List<Map<String, dynamic>> searchDownloadedSongs(
    String query, {
    int limit = 25,
  }) => filterSongsByQuery(downloadedSongs, query, limit: limit);

  @override
  DownloadDuplicate? findDuplicate(Map song) => duplicate;

  @override
  DownloadDuplicate? findExistingCopy(Map song) =>
      duplicate != null && duplicate!.kind != DownloadDuplicateKind.downloading
      ? duplicate
      : null;

  @override
  Future<void> downloadSong(Map song) async {
    downloadCalls.add(Map<String, dynamic>.from(song));
    final id = song['videoId']?.toString() ?? '';
    entries[id] = {
      'videoId': id,
      'title': song['title'],
      'status': 'DOWNLOADING',
    };
    downloadsNotifier.value = entries.values.toList();
  }

  @override
  Future<void> resumeDownload(Map song) async {
    resumeCalls.add(Map<String, dynamic>.from(song));
  }

  @override
  ValueNotifier<double>? getProgressNotifier(String videoId) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMediaPlayer extends ChangeNotifier implements MediaPlayer {
  final List<List<Map<String, dynamic>>> playedAll = [];
  final List<String?> queueIds = [];

  @override
  final ValueNotifier<MediaItem?> currentSongNotifier = ValueNotifier(null);

  @override
  final ValueNotifier<ButtonState> buttonState = ValueNotifier(
    ButtonState.paused,
  );

  @override
  final ValueNotifier<String?> activeQueueId = ValueNotifier(null);

  @override
  Future<void> playAll(List songs, {int index = 0, String? queueId}) async {
    playedAll.add(songs.cast<Map<String, dynamic>>());
    queueIds.add(queueId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSettingsManager implements SettingsManager {
  Set<String>? _savedSources;

  @override
  Set<String>? get savedSearchSources => _savedSources;

  @override
  void setSearchSources(Set<String> names) {
    _savedSources = Set.of(names);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSearchHistory implements SearchHistory {
  final List<String> added = [];
  final List<String> saved = [];
  Completer<void>? clearCompleter;

  @override
  Future<void> add(String value) async {
    added.add(value);
    saved.add(value);
  }

  @override
  List<Map<String, dynamic>> getList({String? filter}) => [
    for (final query in saved)
      {'type': 'TEXT', 'query': query, 'isHistory': true},
  ];

  @override
  Future<void> clear() async {
    final pending = clearCompleter;
    if (pending != null) await pending.future;
    saved.clear();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHistoryManager implements HistoryManager {
  @override
  final _FakeSearchHistory searches = _FakeSearchHistory();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeYTMusic ytmusic;
  late _FakeDownloadManager downloads;
  late _FakeLocalMusicService local;
  late _FakeMediaPlayer player;
  late _FakeHistoryManager historyManager;

  setUp(() async {
    await GetIt.I.reset();
    NetworkStatus.debugCheck = () async => [ConnectivityResult.wifi];
    NetworkStatus.debugChanges = const Stream.empty();
    ytmusic = _FakeYTMusic();
    downloads = _FakeDownloadManager();
    local = _FakeLocalMusicService([
      {
        'videoId': 'local:1',
        'local': true,
        'filePath': '/tmp/blue_moon.mp3',
        'title': 'Blue Moon',
        'artist': 'The Tests',
        'subtitle': 'The Tests',
      },
    ]);
    player = _FakeMediaPlayer();
    historyManager = _FakeHistoryManager();
    GetIt.I.registerSingleton<YTMusic>(ytmusic);
    GetIt.I.registerSingleton<LocalMusicService>(local);
    GetIt.I.registerSingleton<DownloadManager>(downloads);
    GetIt.I.registerSingleton<MediaPlayer>(player);
    GetIt.I.registerSingleton<SettingsManager>(_FakeSettingsManager());
    GetIt.I.registerSingleton<HistoryManager>(historyManager);
  });

  tearDown(() async {
    NetworkStatus.debugCheck = null;
    NetworkStatus.debugChanges = null;
    await GetIt.I.reset();
  });

  Widget wrap({Locale locale = const Locale('en'), double textScale = 1.0}) {
    return MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      theme: ThemeData.dark(useMaterial3: true),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const SearchPage(),
    );
  }

  Future<void> submitSearch(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField).first, query);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
  }

  testWidgets('chips show On and Off labels and toggle', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('On'), findsNWidgets(4));
    expect(find.text('Off'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('search-source-streaming')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('search-source-streaming')),
        matching: find.text('Off'),
      ),
      findsOneWidget,
    );
    expect(find.text('On'), findsNWidgets(3));

    await tester.tap(find.byKey(const ValueKey('search-source-streaming')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('search-source-streaming')),
        matching: find.text('On'),
      ),
      findsOneWidget,
    );
    expect(find.text('Off'), findsNothing);
  });

  testWidgets('shows a section for every enabled source and zero matches', (
    tester,
  ) async {
    ytmusic.streamingSong = {
      'videoId': 'yt-1',
      'title': 'Blue Stream',
      'subtitle': 'Stream Artist',
    };
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await submitSearch(tester, 'blue');

    expect(find.text('Blue Moon'), findsOneWidget);
    expect(find.text('Blue Stream'), findsOneWidget);
    expect(find.text('Local files'), findsNWidgets(2));
    expect(find.text('Downloads'), findsNWidgets(2));
    expect(find.text('Streaming'), findsNWidgets(2));
    expect(find.text('Remote servers'), findsNWidgets(2));
    expect(find.text('No matches in Downloads.'), findsOneWidget);
    expect(find.text('No matches in Remote servers.'), findsOneWidget);
    expect(find.text('No matches in Local files.'), findsNothing);
    expect(find.text('No matches in Streaming.'), findsNothing);
  });

  testWidgets('offline search skips streaming and remote sections', (
    tester,
  ) async {
    NetworkStatus.debugCheck = () async => [ConnectivityResult.none];
    ytmusic.streamingSong = {
      'videoId': 'yt-1',
      'title': 'Blue Stream',
      'subtitle': 'Stream Artist',
    };
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await submitSearch(tester, 'blue');

    expect(find.text('Blue Moon'), findsOneWidget);
    expect(find.text('Blue Stream'), findsNothing);
    expect(ytmusic.searchCalls, 0);
    expect(find.text('Skipped while offline.'), findsNWidgets(2));
    expect(find.text('No matches in Streaming.'), findsNothing);
    expect(find.text('No matches in Remote servers.'), findsNothing);
  });

  testWidgets('reconnect refreshes skipped search sections automatically', (
    tester,
  ) async {
    final changes = StreamController<List<ConnectivityResult>>();
    addTearDown(changes.close);
    NetworkStatus.debugChanges = changes.stream;
    NetworkStatus.debugCheck = () async => [ConnectivityResult.none];
    ytmusic.streamingSong = {
      'videoId': 'yt-1',
      'title': 'Blue Stream',
      'subtitle': 'Stream Artist',
    };
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await submitSearch(tester, 'blue');
    expect(find.text('Skipped while offline.'), findsNWidgets(2));
    expect(ytmusic.searchCalls, 0);

    NetworkStatus.debugCheck = () async => [ConnectivityResult.wifi];
    changes.add([ConnectivityResult.wifi]);
    await tester.pumpAndSettle();

    expect(find.text('Blue Stream'), findsOneWidget);
    expect(find.text('Skipped while offline.'), findsNothing);
    expect(ytmusic.searchCalls, 4);
  });

  testWidgets('filters results by source, type and duration', (tester) async {
    local.songs[0]['duration_seconds'] = 120;
    ytmusic.streamingSong = {
      'videoId': 'yt-1',
      'title': 'Blue Stream',
      'subtitle': 'Stream Artist',
      'type': 'VIDEO',
      'duration_seconds': 400,
    };
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();
    await submitSearch(tester, 'blue');

    expect(find.text('Blue Moon'), findsOneWidget);
    expect(find.text('Blue Stream'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('search-filter-source')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Local files').last);
    await tester.pumpAndSettle();
    expect(find.text('Blue Moon'), findsOneWidget);
    expect(find.text('Blue Stream'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('search-filter-source')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All sources').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('search-filter-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Videos').last);
    await tester.pumpAndSettle();
    expect(find.text('Blue Stream'), findsOneWidget);
    expect(find.text('Blue Moon'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('search-filter-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All types').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('search-filter-duration')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Under 3 min').last);
    await tester.pumpAndSettle();
    expect(find.text('Blue Moon'), findsOneWidget);
    expect(find.text('Blue Stream'), findsNothing);
  });

  testWidgets('video results appear and match type and length filters', (
    tester,
  ) async {
    ytmusic.streamingSong = {
      'videoId': 'yt-song',
      'title': 'Blue Song',
      'subtitle': 'Stream Artist • 2:00',
      'duration_seconds': 120,
    };
    ytmusic.streamingVideo = {
      'videoId': 'yt-video',
      'title': 'Blue Video',
      'subtitle': 'Video Artist • 4:00',
    };
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();
    await submitSearch(tester, 'blue');

    expect(find.text('Blue Song'), findsOneWidget);
    expect(find.text('Blue Video'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('search-filter-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Videos').last);
    await tester.pumpAndSettle();
    expect(find.text('Blue Video'), findsOneWidget);
    expect(find.text('Blue Song'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('search-filter-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All types').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('search-filter-duration')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3-10 min').last);
    await tester.pumpAndSettle();
    expect(find.text('Blue Video'), findsOneWidget);
    expect(find.text('Blue Song'), findsNothing);
  });

  testWidgets('chooses an artist type before the first search', (tester) async {
    ytmusic.streamingSong = {
      'videoId': 'yt-song',
      'title': 'Blue Song',
      'subtitle': 'Stream Artist',
    };
    ytmusic.streamingArtist = {
      'title': 'Blue Artist',
      'type': 'ARTIST',
      'endpoint': {'browseId': 'UC-blue'},
    };
    ytmusic.streamingAlbum = {
      'title': 'Blue Album',
      'type': 'ALBUM',
      'endpoint': {'browseId': 'MPRE-blue'},
    };
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('search-filter-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Artists').last);
    await tester.pumpAndSettle();
    expect(find.text('Artists'), findsOneWidget);

    await submitSearch(tester, 'blue');

    expect(find.text('Blue Artist'), findsOneWidget);
    expect(find.text('Blue Song'), findsNothing);
    expect(find.text('Blue Album'), findsNothing);
    expect(ytmusic.searchFilters.toSet(), {'artists'});
  });

  testWidgets('shows finished sources while another source is still loading', (
    tester,
  ) async {
    ytmusic.streamingSong = {
      'videoId': 'yt-1',
      'title': 'Blue Stream',
      'subtitle': 'Stream Artist',
    };
    final gate = Completer<void>();
    ytmusic.searchGate = gate;
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'blue');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Blue Moon'), findsOneWidget);
    expect(find.text('No matches in Streaming.'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsWidgets);

    gate.complete();
    ytmusic.searchGate = null;
    await tester.pumpAndSettle();
    expect(find.text('Blue Stream'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('searches artists and albums and filters them by type', (
    tester,
  ) async {
    ytmusic.streamingSong = {
      'videoId': 'yt-song',
      'title': 'Blue Song',
      'subtitle': 'Stream Artist',
      'duration_seconds': 120,
    };
    ytmusic.streamingArtist = {
      'title': 'Blue Artist',
      'subtitle': 'Artist',
      'type': 'ARTIST',
      'endpoint': {'browseId': 'UC-blue'},
    };
    ytmusic.streamingAlbum = {
      'title': 'Blue Album',
      'subtitle': 'Blue Artist • 2020',
      'endpoint': {'browseId': 'MPRE-blue'},
    };
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();
    await submitSearch(tester, 'blue');

    expect(ytmusic.searchFilters.toSet(), {
      'songs',
      'videos',
      'artists',
      'albums',
    });
    expect(find.text('Blue Song'), findsOneWidget);
    expect(find.text('Blue Artist'), findsOneWidget);
    expect(find.text('Blue Album'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('search-browse-artist-UC-blue')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('search-browse-album-MPRE-blue')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('search-filter-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Artists').last);
    await tester.pumpAndSettle();
    expect(find.text('Blue Artist'), findsOneWidget);
    expect(find.text('Blue Album'), findsNothing);
    expect(find.text('Blue Song'), findsNothing);
    expect(
      find.byKey(const ValueKey('search-play-all-streaming')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('search-shuffle-streaming')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey('search-filter-duration')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Under 3 min').last);
    await tester.pumpAndSettle();
    expect(find.text('Blue Artist'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('search-filter-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Albums').last);
    await tester.pumpAndSettle();
    expect(find.text('Blue Album'), findsOneWidget);
    expect(find.text('Blue Artist'), findsNothing);
    expect(find.text('Blue Song'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('search-filter-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Songs').last);
    await tester.pumpAndSettle();
    expect(find.text('Blue Song'), findsOneWidget);
    expect(find.text('Blue Artist'), findsNothing);
    expect(find.text('Blue Album'), findsNothing);
    expect(
      find.byKey(const ValueKey('search-play-all-streaming')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('search-play-all-streaming')));
    await tester.pump();
    expect(player.playedAll.last.map((song) => song['videoId']), ['yt-song']);
  });

  testWidgets('artist and album results open their browsing pages', (
    tester,
  ) async {
    ytmusic.streamingArtist = {
      'title': 'Blue Artist',
      'type': 'ARTIST',
      'endpoint': {'browseId': 'UC-blue'},
    };
    ytmusic.streamingAlbum = {
      'title': 'Blue Album',
      'type': 'ALBUM',
      'endpoint': {'browseId': 'MPRE-blue'},
    };
    Object? browseExtra;
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SearchPage()),
        GoRoute(
          path: '/browse',
          builder: (context, state) {
            browseExtra = state.extra;
            return const Scaffold(body: Text('Browse page'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        locale: const Locale('en'),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        theme: ThemeData.dark(useMaterial3: true),
      ),
    );
    await tester.pumpAndSettle();
    await submitSearch(tester, 'blue');

    await tester.tap(
      find.byKey(const ValueKey('search-browse-artist-UC-blue')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Browse page'), findsOneWidget);
    expect(browseExtra, {
      'endpoint': {'browseId': 'UC-blue'},
    });

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('search-browse-album-MPRE-blue')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Browse page'), findsOneWidget);
    expect(browseExtra, {
      'endpoint': {'browseId': 'MPRE-blue'},
    });
  });

  testWidgets('Play all uses only the filtered results', (tester) async {
    local.songs[0]['duration_seconds'] = 120;
    local.songs.add({
      'videoId': 'local:2',
      'local': true,
      'filePath': '/tmp/blue_sky.mp3',
      'title': 'Blue Sky',
      'duration_seconds': 300,
    });
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();
    await submitSearch(tester, 'blue');

    await tester.tap(find.byKey(const ValueKey('search-filter-duration')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Under 3 min').last);
    await tester.pumpAndSettle();
    expect(find.text('Blue Moon'), findsOneWidget);
    expect(find.text('Blue Sky'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('search-play-all-local')));
    await tester.pump();
    expect(player.playedAll.last.map((s) => s['videoId']), ['local:1']);
  });

  testWidgets('downloads a streaming result from its tile', (tester) async {
    ytmusic.streamingSong = {
      'videoId': 'yt-3',
      'title': 'Blue Stream',
      'subtitle': 'Stream Artist',
    };
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();
    await submitSearch(tester, 'blue');

    expect(find.byKey(const ValueKey('search-download-yt-3')), findsOneWidget);
    expect(find.text('Downloaded'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('search-download-yt-3')));
    await tester.pump();
    expect(downloads.downloadCalls.single['videoId'], 'yt-3');
    expect(find.byKey(const ValueKey('search-download-yt-3')), findsNothing);
    expect(find.byTooltip('Downloading'), findsOneWidget);

    downloads.entries['yt-3'] = {'videoId': 'yt-3', 'status': 'DOWNLOADED'};
    downloads.downloadsNotifier.value = downloads.entries.values.toList();
    await tester.pump();
    expect(find.text('Downloaded'), findsOneWidget);
    expect(find.byKey(const ValueKey('search-download-yt-3')), findsNothing);
  });

  testWidgets('does not download an existing song and shows its path', (
    tester,
  ) async {
    ytmusic.streamingSong = {
      'videoId': 'yt-4',
      'title': 'Blue Stream',
      'subtitle': 'Stream Artist',
    };
    downloads.duplicate = const DownloadDuplicate(
      kind: DownloadDuplicateKind.downloads,
      path: '/music/Blue Stream.m4a',
      videoId: 'yt-old',
    );
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();
    await submitSearch(tester, 'blue');

    expect(find.byIcon(Icons.download_done_rounded), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('search-download-yt-4')));
    await tester.pump();

    expect(downloads.downloadCalls, isEmpty);
    expect(
      find.text('Already in Downloads: /music/Blue Stream.m4a'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });

  testWidgets('shows recent searches when the search box is empty', (
    tester,
  ) async {
    historyManager.searches.saved.addAll(['old song', 'blue']);
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Recent searches'), findsOneWidget);
    expect(find.byKey(const ValueKey('search-recent-list')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('search-recent-list')),
        matching: find.text('blue'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('search-recent-0')));
    await tester.pumpAndSettle();
    expect(find.text('Blue Moon'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      'blue',
    );
    expect(find.text('Recent searches'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('search-clear-query')));
    await tester.pumpAndSettle();
    expect(find.text('Recent searches'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('search-clear-recent')));
    await tester.pumpAndSettle();
    expect(find.text('Recent searches'), findsNothing);
    expect(
      find.text('Search local files, downloads, streaming and remote servers.'),
      findsOneWidget,
    );
  });

  testWidgets('clearing recent searches can finish after the page closes', (
    tester,
  ) async {
    historyManager.searches.saved.add('blue');
    historyManager.searches.clearCompleter = Completer<void>();
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('search-clear-recent')));
    await tester.pump();
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    historyManager.searches.clearCompleter!.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a Downloaded badge on downloaded streaming results', (
    tester,
  ) async {
    ytmusic.streamingSong = {
      'videoId': 'yt-1',
      'title': 'Blue Stream',
      'subtitle': 'Stream Artist',
    };
    downloads.downloadedIds.add('yt-1');
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await submitSearch(tester, 'blue');

    expect(find.text('Downloaded'), findsOneWidget);
    expect(find.text('Blue Stream'), findsOneWidget);
  });

  testWidgets(
    'Downloaded filter includes a result matched by title and artist',
    (tester) async {
      ytmusic.streamingSong = {
        'videoId': 'yt-5',
        'title': 'Blue Stream',
        'subtitle': 'Stream Artist',
      };
      downloads.duplicate = const DownloadDuplicate(
        kind: DownloadDuplicateKind.downloads,
        path: '/music/Blue Stream.m4a',
        videoId: 'yt-old',
      );
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();
      await submitSearch(tester, 'blue');

      await tester.tap(find.byKey(const ValueKey('search-filter-type')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Downloaded').last);
      await tester.pumpAndSettle();

      expect(find.text('Blue Stream'), findsOneWidget);
    },
  );

  testWidgets(
    'does not show a Downloaded badge for streaming songs not saved',
    (tester) async {
      ytmusic.streamingSong = {
        'videoId': 'yt-2',
        'title': 'Blue Stream',
        'subtitle': 'Stream Artist',
      };
      await tester.pumpWidget(wrap());
      await tester.pumpAndSettle();

      await submitSearch(tester, 'blue');

      expect(find.text('Blue Stream'), findsOneWidget);
      expect(find.text('Downloaded'), findsNothing);
    },
  );

  testWidgets('Play all and Shuffle play the songs in a section', (
    tester,
  ) async {
    local.songs.add({
      'videoId': 'local:2',
      'local': true,
      'filePath': '/tmp/blue_sky.mp3',
      'title': 'Blue Sky',
      'artist': 'The Tests',
      'subtitle': 'The Tests',
    });
    ytmusic.streamingSong = {
      'videoId': 'yt-1',
      'title': 'Blue Stream',
      'subtitle': 'Stream Artist',
    };
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();
    await submitSearch(tester, 'blue');

    expect(
      find.byKey(const ValueKey('search-play-all-downloads')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('search-shuffle-remote')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('search-play-all-local')));
    await tester.pump();
    expect(player.playedAll.last.map((s) => s['videoId']), [
      'local:1',
      'local:2',
    ]);
    expect(player.queueIds.last, 'search:local');

    await tester.tap(find.byKey(const ValueKey('search-shuffle-local')));
    await tester.pump();
    expect(player.playedAll.last.map((s) => s['videoId']).toSet(), {
      'local:1',
      'local:2',
    });
    expect(player.queueIds.last, 'search:local:shuffle');

    await tester.tap(find.byKey(const ValueKey('search-play-all-streaming')));
    await tester.pump();
    expect(player.playedAll.last.map((s) => s['videoId']), ['yt-1']);
    expect(player.queueIds.last, 'search:streaming');
  });

  testWidgets('turning off a source removes its section after the search', (
    tester,
  ) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await submitSearch(tester, 'blue');
    expect(find.text('Downloads'), findsNWidgets(2));
    expect(find.text('Remote servers'), findsNWidgets(2));
    expect(find.text('No matches in Downloads.'), findsOneWidget);
    expect(find.text('No matches in Remote servers.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('search-source-downloads')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('search-source-remote')));
    await tester.pumpAndSettle();

    expect(find.text('Downloads'), findsOneWidget);
    expect(find.text('Remote servers'), findsOneWidget);
    expect(find.text('No matches in Downloads.'), findsNothing);
    expect(find.text('No matches in Remote servers.'), findsNothing);
    expect(find.text('Local files'), findsNWidgets(2));
    expect(find.text('Streaming'), findsNWidgets(2));
    expect(find.text('Blue Moon'), findsOneWidget);
    expect(find.text('No matches in Streaming.'), findsOneWidget);
  });

  testWidgets('shows translated labels with large text', (tester) async {
    historyManager.searches.saved.add('chanson');
    await tester.pumpWidget(wrap(locale: const Locale('fr'), textScale: 2.0));
    await tester.pumpAndSettle();

    expect(find.text('Recherches récentes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final code in ['es', 'fr', 'hi', 'tr', 'ur']) {
    testWidgets('search results and filters fit large text in $code', (
      tester,
    ) async {
      ytmusic.streamingSong = {
        'videoId': 'yt-1',
        'title': 'Una cancion en streaming con un titulo muy largo',
        'subtitle': 'Un artista con un nombre muy largo',
        'duration_seconds': 200,
      };
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(wrap(locale: Locale(code), textScale: 2.0));
      await tester.pumpAndSettle();
      await submitSearch(tester, 'blue');

      expect(
        find.byKey(const ValueKey('search-filter-source')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  test('keeps the newest search when an older search returns late', () async {
    final slow = Completer<List<Map<String, dynamic>>>();
    final fast = Completer<List<Map<String, dynamic>>>();
    final cubit = SearchCubit(
      ytmusic,
      unifiedSearch: UnifiedSearchService(
        localSearch: (query) => query == 'old' ? slow.future : fast.future,
        offlineCheck: () async => false,
      ),
      settings: GetIt.I<SettingsManager>(),
    );
    addTearDown(cubit.close);

    final oldSearch = cubit.search('old');
    await Future<void>.delayed(Duration.zero);
    final newSearch = cubit.search('new');
    fast.complete([
      {'videoId': 'new-1', 'title': 'New'},
    ]);
    await newSearch;
    expect(
      (cubit.state as SearchSuccess).results
          .itemsFor(SearchSource.local)
          .single['videoId'],
      'new-1',
    );

    slow.complete([
      {'videoId': 'old-1', 'title': 'Old'},
    ]);
    await oldSearch;
    expect(
      (cubit.state as SearchSuccess).results
          .itemsFor(SearchSource.local)
          .single['videoId'],
      'new-1',
    );
  });

  test('clearing the box ignores a late search result', () async {
    final slow = Completer<List<Map<String, dynamic>>>();
    final cubit = SearchCubit(
      ytmusic,
      unifiedSearch: UnifiedSearchService(
        localSearch: (query) => slow.future,
        offlineCheck: () async => false,
      ),
      settings: GetIt.I<SettingsManager>(),
    );
    addTearDown(cubit.close);

    final search = cubit.search('old');
    await Future<void>.delayed(Duration.zero);
    cubit.clearSearch();
    expect(cubit.state, isA<SearchInitial>());

    slow.complete([
      {'videoId': 'old-1', 'title': 'Old'},
    ]);
    await search;
    expect(cubit.state, isA<SearchInitial>());
  });
}
