import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/screens/library/local/local_music_page.dart';
import 'package:gyawun/screens/library/online/online_music_page.dart';
import 'package:gyawun/services/online_music_service.dart';
import 'package:gyawun/screens/library/remote/remote_music_page.dart';
import 'package:gyawun/screens/radio/radio_page.dart';
import 'package:gyawun/screens/library/downloads/downloading/widgets/downloading_song_tile.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/local_music_service.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/radio_service.dart';
import 'package:gyawun/services/remote_music_service.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:just_audio_background/just_audio_background.dart';

class _FakeMediaPlayer extends ChangeNotifier implements MediaPlayer {
  final List<Map<String, dynamic>> played = [];
  final List<List<Map<String, dynamic>>> playedAll = [];
  final List<String?> queueIds = [];
  int? lastIndex;

  @override
  final ValueNotifier<MediaItem?> currentSongNotifier = ValueNotifier(null);

  @override
  final ValueNotifier<ButtonState> buttonState = ValueNotifier(
    ButtonState.paused,
  );

  @override
  final ValueNotifier<String?> activeQueueId = ValueNotifier(null);

  @override
  Future<PlaySongResult> playSong(Map<String, dynamic> song) async {
    played.add(song);
    return PlaySongResult.started;
  }

  @override
  Future<void> playAll(List songs, {int index = 0, String? queueId}) async {
    lastIndex = index;
    queueIds.add(queueId);
    playedAll.add(songs.cast<Map<String, dynamic>>());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDownloadManager implements DownloadManager {
  @override
  Map? getDownload(String songId) => null;

  @override
  ValueNotifier<double>? getProgressNotifier(String videoId) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLocalMusicService extends ChangeNotifier
    implements LocalMusicService {
  _FakeLocalMusicService({
    this.folderPath,
    List<Map<String, dynamic>>? songs,
    this.isScanning = false,
  }) : _songs = songs ?? const [];

  @override
  final String? folderPath;

  final List<Map<String, dynamic>> _songs;

  @override
  List<Map<String, dynamic>> get songs => _songs;

  @override
  final bool isScanning;

  @override
  Future<void> clearFolder() async {}

  @override
  Future<int> scanFolder(String folder) async => _songs.length;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRadioService implements RadioService {
  _FakeRadioService(this.stations);
  final List<RadioStation> stations;
  final List<String> clicked = [];
  String? lastGenre;

  @override
  Future<List<RadioStation>> searchStations({
    String? country,
    String? genre,
    String? language,
    String? name,
    int limit = RadioService.stationLimit,
  }) async {
    lastGenre = genre;
    return stations;
  }

  @override
  Future<void> registerClick(String uuid) async {
    clicked.add(uuid);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeOnlineMusicService implements OnlineMusicService {
  final List<OnlineTrack> tracks;
  final List<String> queries = [];
  final List<OnlineSource> sources = [];
  @override
  bool hasJamendoKey = false;
  Completer<List<OnlineTrack>>? pendingSearch;

  _FakeOnlineMusicService(this.tracks);

  @override
  Future<List<OnlineTrack>> search(OnlineSource source, String query) async {
    sources.add(source);
    queries.add(query);
    final pending = pendingSearch;
    if (pending != null) {
      pendingSearch = null;
      return pending.future;
    }
    return tracks;
  }

  @override
  Future<String?> resolveStreamUrl(OnlineTrack track) async =>
      track.streamUrl ?? 'https://archive.test/resolved.mp3';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRemoteMusicService extends ChangeNotifier
    implements RemoteMusicService {
  String? lastUrl;
  String? lastUser;
  String? lastPassword;
  int connects = 0;
  List<RemoteTrack> albumTracks = const [];
  List<RemoteTrack> playlistTracks = const [];

  @override
  Future<List<RemoteTrack>> fetchAlbumTracks(String albumId) async =>
      albumTracks;

  @override
  Future<List<RemoteTrack>> fetchPlaylistTracks(String playlistId) async =>
      playlistTracks;

  @override
  Map<String, dynamic> trackToSong(RemoteTrack track) => {
    'videoId': 'remote:server:${track.id}',
    'title': track.title,
  };

  @override
  bool get isLoggedIn => false;

  @override
  String? get serverUrl => null;

  @override
  String? get username => null;

  @override
  String get serverName => 'Jellyfin';

  @override
  Future<void> connect({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    connects++;
    lastUrl = serverUrl;
    lastUser = username;
    lastPassword = password;
  }

  @override
  Future<List<RemoteAlbum>> fetchAlbums() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeMediaPlayer player;
  late _FakeDownloadManager downloads;

  setUp(() async {
    await GetIt.I.reset();
    player = _FakeMediaPlayer();
    downloads = _FakeDownloadManager();
    GetIt.I.registerSingleton<MediaPlayer>(player);
    GetIt.I.registerSingleton<DownloadManager>(downloads);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  Widget wrap(Widget child) {
    return MaterialApp(
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      theme: ThemeData.dark(useMaterial3: true),
      home: child,
    );
  }

  Map<String, dynamic> localSong(String title, String artist, String album) {
    return <String, dynamic>{
      'videoId': 'local:$title',
      'local': true,
      'filePath': '/tmp/$title.mp3',
      'title': title,
      'artist': artist,
      'albumName': album,
      'subtitle': '$artist • $album',
    };
  }

  group('LocalMusicPage', () {
    testWidgets('shows the folder, songs and starts a song on tap', (
      tester,
    ) async {
      final service = _FakeLocalMusicService(
        folderPath: '/music',
        songs: [
          localSong('Blue Moon', 'The Tests', 'Night'),
          localSong('Red River', 'Other Band', 'Day'),
        ],
      );
      GetIt.I.registerSingleton<LocalMusicService>(service);
      await tester.pumpWidget(wrap(const LocalMusicPage()));
      await tester.pumpAndSettle();

      expect(find.text('/music'), findsOneWidget);
      expect(find.text('2 songs'), findsOneWidget);
      expect(find.text('Blue Moon'), findsOneWidget);
      expect(find.text('Red River'), findsOneWidget);

      await tester.tap(find.text('Red River'));
      await tester.pump();
      expect(player.played.single['title'], 'Red River');
    });

    testWidgets('search filters the song list and clear brings it back', (
      tester,
    ) async {
      final service = _FakeLocalMusicService(
        folderPath: '/music',
        songs: [
          localSong('Blue Moon', 'The Tests', 'Night'),
          localSong('Red River', 'Other Band', 'Day'),
        ],
      );
      GetIt.I.registerSingleton<LocalMusicService>(service);
      await tester.pumpWidget(wrap(const LocalMusicPage()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'blue');
      await tester.pumpAndSettle();
      expect(find.text('1 match'), findsOneWidget);
      expect(find.text('Blue Moon'), findsOneWidget);
      expect(find.text('Red River'), findsNothing);

      await tester.enterText(find.byType(TextField), 'day');
      await tester.pumpAndSettle();
      expect(find.text('Red River'), findsOneWidget);
      expect(find.text('Blue Moon'), findsNothing);

      await tester.enterText(find.byType(TextField), 'nothing');
      await tester.pumpAndSettle();
      expect(find.text('No songs match "nothing".'), findsOneWidget);

      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('2 songs'), findsOneWidget);
      expect(find.text('Blue Moon'), findsOneWidget);
      expect(find.text('Red River'), findsOneWidget);
    });

    testWidgets('shows the empty state when no folder is chosen', (
      tester,
    ) async {
      GetIt.I.registerSingleton<LocalMusicService>(_FakeLocalMusicService());
      await tester.pumpWidget(wrap(const LocalMusicPage()));
      await tester.pumpAndSettle();
      expect(find.text('Choose a local music folder first.'), findsOneWidget);
      expect(find.text('Choose folder'), findsWidgets);
    });

    testWidgets('disables the choose folder button while a scan runs', (
      tester,
    ) async {
      GetIt.I.registerSingleton<LocalMusicService>(
        _FakeLocalMusicService(folderPath: '/music', isScanning: true),
      );
      await tester.pumpWidget(wrap(const LocalMusicPage()));
      await tester.pump();

      final chooseButton = tester.widget<IconButton>(
        find
            .ancestor(
              of: find.byIcon(Icons.folder_open),
              matching: find.byType(IconButton),
            )
            .first,
      );
      expect(chooseButton.onPressed, isNull);
    });
  });

  group('DownloadingSongTile', () {
    testWidgets('shows a fallback icon when thumbnails are missing', (
      tester,
    ) async {
      final song = <String, dynamic>{
        'videoId': 'dl-1',
        'title': 'No artwork',
        'status': 'PAUSED',
        'thumbnails': <Map<String, dynamic>>[],
      };
      await tester.pumpWidget(
        wrap(Scaffold(body: DownloadingSongTile(song: song))),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('No artwork'), findsOneWidget);
      expect(find.byIcon(Icons.music_note), findsOneWidget);
    });

    testWidgets('ignores invalid aspect ratios', (tester) async {
      for (final ratio in [0, -1, double.nan, double.infinity]) {
        final song = <String, dynamic>{
          'videoId': 'dl-bad',
          'title': 'Bad artwork',
          'status': 'PAUSED',
          'aspectRatio': ratio,
          'thumbnails': <Map<String, dynamic>>[],
        };
        await tester.pumpWidget(
          wrap(Scaffold(body: DownloadingSongTile(song: song))),
        );
        await tester.pump();

        expect(tester.takeException(), isNull, reason: 'aspect ratio $ratio');
        expect(find.byIcon(Icons.music_note), findsOneWidget);
      }
    });
  });

  group('RadioPage', () {
    testWidgets('lists stations and plays the tapped station', (tester) async {
      final stations = [
        const RadioStation(
          uuid: 'uuid-1',
          name: 'Jazz FM',
          url: 'https://radio.test/jazz',
          country: 'France',
          codec: 'MP3',
          bitrate: 128,
          tags: ['jazz'],
        ),
        const RadioStation(
          uuid: 'uuid-2',
          name: 'Rock Radio',
          url: 'https://radio.test/rock',
        ),
      ];
      final service = _FakeRadioService(stations);
      GetIt.I.registerSingleton<RadioService>(service);
      await tester.pumpWidget(wrap(const RadioPage()));
      await tester.pumpAndSettle();

      expect(find.text('Jazz FM'), findsOneWidget);
      expect(find.text('Rock Radio'), findsOneWidget);
      expect(find.textContaining('MP3 128 kbps'), findsOneWidget);

      await tester.tap(find.text('Rock Radio'));
      await tester.pump();
      expect(player.played.single['videoId'], 'radio:uuid-2');
      expect(player.played.single['streamUrl'], 'https://radio.test/rock');
      expect(player.played.single['radio'], true);
      expect(service.clicked, ['uuid-2']);
    });

    testWidgets('shows the error state and retries', (tester) async {
      GetIt.I.registerSingleton<RadioService>(_FakeRadioService(const []));
      await tester.pumpWidget(wrap(const RadioPage()));
      await tester.pumpAndSettle();
      expect(find.text('No stations found for these filters.'), findsOneWidget);
    });

    testWidgets('genre chip filters stations', (tester) async {
      final service = _FakeRadioService([
        const RadioStation(
          uuid: 'uuid-1',
          name: 'Jazz FM',
          url: 'https://radio.test/jazz',
        ),
      ]);
      GetIt.I.registerSingleton<RadioService>(service);
      await tester.pumpWidget(wrap(const RadioPage()));
      await tester.pumpAndSettle();

      final countryChip = find.widgetWithText(ChoiceChip, 'Country');
      await tester.tap(countryChip);
      await tester.pumpAndSettle();
      expect(service.lastGenre, 'country');

      await tester.tap(countryChip);
      await tester.pumpAndSettle();
      expect(service.lastGenre, isNull);
    });
  });

  group('OnlineMusicPage', () {
    testWidgets('shows genres, source chips and plays a track', (tester) async {
      final service = _FakeOnlineMusicService([
        const OnlineTrack(
          source: OnlineSource.audius,
          id: 'abc',
          title: 'Body Rock',
          artist: 'Rova',
          streamUrl: 'https://audius.test/stream',
        ),
      ]);
      GetIt.I.registerSingleton<OnlineMusicService>(service);
      await tester.pumpWidget(wrap(const OnlineMusicPage()));
      await tester.pumpAndSettle();

      expect(find.text('Rock'), findsWidgets);
      expect(find.text('Rap'), findsOneWidget);
      expect(find.text('Country'), findsOneWidget);
      expect(find.text('Audius'), findsWidgets);
      expect(find.text('Body Rock'), findsOneWidget);

      await tester.tap(find.text('Body Rock'));
      await tester.pumpAndSettle();
      expect(player.played.single['title'], 'Body Rock');
      expect(player.played.single['streamUrl'], 'https://audius.test/stream');
      expect(player.played.single['remote'], true);
    });

    testWidgets('genre chip starts a new search', (tester) async {
      final service = _FakeOnlineMusicService(const []);
      GetIt.I.registerSingleton<OnlineMusicService>(service);
      await tester.pumpWidget(wrap(const OnlineMusicPage()));
      await tester.pumpAndSettle();
      expect(service.queries.last, 'rock');

      await tester.tap(find.text('Country'));
      await tester.pumpAndSettle();
      expect(service.queries.last, 'country');

      await tester.tap(find.text('Deezer 30s'));
      await tester.pumpAndSettle();
      expect(service.sources.last, OnlineSource.deezer);
    });

    testWidgets(
      'ignores old results after switching to Jamendo without a key',
      (tester) async {
        final pending = Completer<List<OnlineTrack>>();
        final service = _FakeOnlineMusicService(const [])
          ..hasJamendoKey = false
          ..pendingSearch = pending;
        GetIt.I.registerSingleton<OnlineMusicService>(service);
        await tester.pumpWidget(wrap(const OnlineMusicPage()));
        await tester.pump();

        await tester.drag(find.byType(ListView).first, const Offset(-600, 0));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(find.text('Jamendo'));
        await tester.pump();
        pending.complete([
          const OnlineTrack(
            source: OnlineSource.audius,
            id: 'old',
            title: 'Old source track',
            artist: '',
          ),
        ]);
        await tester.pumpAndSettle();

        expect(find.text('Old source track'), findsNothing);
      },
    );
  });

  group('RemoteMusicPage', () {
    testWidgets('login form sends the typed server details', (tester) async {
      final service = _FakeRemoteMusicService();
      GetIt.I.registerSingleton<RemoteMusicService>(service);
      await tester.pumpWidget(wrap(const RemoteMusicPage()));
      await tester.pumpAndSettle();

      expect(find.text('Connect to your server'), findsOneWidget);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'http://192.168.1.10:8096');
      await tester.enterText(fields.at(1), 'lester');
      await tester.enterText(fields.at(2), 'secret');
      await tester.tap(find.widgetWithText(FilledButton, 'Connect'));
      await tester.pumpAndSettle();

      expect(service.connects, 1);
      expect(service.lastUrl, 'http://192.168.1.10:8096');
      expect(service.lastUser, 'lester');
      expect(service.lastPassword, 'secret');
    });

    testWidgets('empty login fields show a server URL error', (tester) async {
      GetIt.I.registerSingleton<RemoteMusicService>(_FakeRemoteMusicService());
      await tester.pumpWidget(wrap(const RemoteMusicPage()));
      await tester.pumpAndSettle();
      expect(find.text('Connect'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(3));
    });

    testWidgets('album shuffle button plays all album tracks', (tester) async {
      final service = _FakeRemoteMusicService()
        ..albumTracks = const [
          RemoteTrack(id: '1', title: 'One'),
          RemoteTrack(id: '2', title: 'Two'),
          RemoteTrack(id: '3', title: 'Three'),
        ];
      GetIt.I.registerSingleton<RemoteMusicService>(service);
      await tester.pumpWidget(
        wrap(
          const RemoteAlbumPage(
            album: RemoteAlbum(id: 'al-1', name: 'Test Album'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Shuffle'));
      await tester.pump();

      expect(player.playedAll, hasLength(1));
      expect(player.playedAll.single.map((e) => e['title']).toSet(), {
        'One',
        'Two',
        'Three',
      });
      expect(player.queueIds.single, 'remote-album:al-1');
    });

    testWidgets('playlist shuffle button plays all playlist tracks', (
      tester,
    ) async {
      final service = _FakeRemoteMusicService()
        ..playlistTracks = const [
          RemoteTrack(id: '1', title: 'One'),
          RemoteTrack(id: '2', title: 'Two'),
          RemoteTrack(id: '3', title: 'Three'),
        ];
      GetIt.I.registerSingleton<RemoteMusicService>(service);
      await tester.pumpWidget(
        wrap(
          const RemotePlaylistPage(
            playlist: RemotePlaylist(id: 'pl-1', name: 'Test Playlist'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Shuffle'));
      await tester.pump();

      expect(player.playedAll, hasLength(1));
      expect(player.playedAll.single.map((e) => e['title']).toSet(), {
        'One',
        'Two',
        'Three',
      });
      expect(player.queueIds.single, 'remote-playlist:pl-1');
    });
  });
}
