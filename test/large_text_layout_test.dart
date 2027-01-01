import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/screens/library/health/library_health_page.dart';
import 'package:gyawun/screens/settings/player/player_settings_page.dart';
import 'package:gyawun/screens/shell/widgets/bottom_player.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/library.dart';
import 'package:gyawun/services/local_music_service.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:provider/provider.dart';

class _FakeLocalMusicService extends ChangeNotifier
    implements LocalMusicService {
  _FakeLocalMusicService(
    this._songs, {
    List<Map<String, dynamic>> missingSongs = const [],
  }) : _missingSongs = missingSongs;
  final List<Map<String, dynamic>> _songs;
  final List<Map<String, dynamic>> _missingSongs;

  @override
  List<Map<String, dynamic>> get songs => _songs;

  @override
  List<Map<String, dynamic>> get missingSongs => _missingSongs;

  @override
  String? get folderPath => '/music';

  @override
  Future<int> refreshFolder() async => _songs.length;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDownloadManager extends ChangeNotifier implements DownloadManager {
  _FakeDownloadManager(this.downloadsNotifier);
  @override
  final ValueNotifier<List<Map>> downloadsNotifier;

  @override
  Map? getDownload(String songId) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLibraryService extends ChangeNotifier implements LibraryService {
  _FakeLibraryService(this.playlists);
  @override
  final Map playlists;

  @override
  Map? getPlaylist(String playlistId) => playlists[playlistId] as Map?;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSettingsManager extends ChangeNotifier implements SettingsManager {
  @override
  bool skipSilence = false;
  @override
  bool gaplessPlayback = false;
  @override
  bool playDownloadsFirst = true;
  @override
  int crossfadeSeconds = 6;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAudioPlayer implements AudioPlayer {
  @override
  Stream<SequenceState> get sequenceStateStream => const Stream.empty();
  @override
  bool get hasNext => true;
  @override
  bool get playing => false;
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> seekToNext() async {}
  @override
  Future<void> seekToPrevious() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMediaPlayer extends ChangeNotifier implements MediaPlayer {
  _FakeMediaPlayer(this.item);
  final MediaItem? item;
  final _FakeAudioPlayer _player = _FakeAudioPlayer();
  @override
  final ValueNotifier<ButtonState> buttonState = ValueNotifier(
    ButtonState.paused,
  );
  @override
  final ValueNotifier<ProgressBarState> progressBarState = ValueNotifier(
    ProgressBarState(total: const Duration(minutes: 4)),
  );

  @override
  AudioPlayer get player => _player;

  @override
  Stream<
    ({
      List<IndexedAudioSource>? sequence,
      int? currentIndex,
      MediaItem? currentItem,
    })
  >
  get currentTrackStream =>
      Stream.value((sequence: null, currentIndex: 0, currentItem: item));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

MediaItem _item() => MediaItem(
  id: 'song-1',
  title: 'Un titre de chanson vraiment tres long pour tester la mise en page',
  artist: 'Un artiste avec un nom tres long',
  extras: const {
    'videoId': 'yt-1',
    'title': 'Test Song',
    'artists': [
      {'name': 'The Tests'},
    ],
  },
);

Widget _wrap(Widget child, {Locale locale = const Locale('es')}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: S.delegate.supportedLocales,
    localizationsDelegates: const [
      S.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    theme: ThemeData.dark(useMaterial3: true),
    builder: (context, widget) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: const TextScaler.linear(2.0)),
      child: widget!,
    ),
    home: child,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await GetIt.I.reset();
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  Future<void> setPhoneSize(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  for (final code in const ['es', 'fr', 'hi', 'tr', 'ur']) {
    testWidgets('library health page fits large text in $code', (tester) async {
      await GetIt.I.reset();
      final tempDir = Directory.systemTemp.createTempSync('mj-health-layout');
      addTearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });
      final localDup = File('${tempDir.path}/local-dup.mp3');
      localDup.writeAsBytesSync(const [1]);
      final downloadDup = File('${tempDir.path}/download-dup.m4a');
      downloadDup.writeAsBytesSync(const [1]);
      final local = _FakeLocalMusicService(
        [
          {
            'videoId': 'local:missing-1',
            'local': true,
            'title': 'Una cancion local con un titulo muy largo para probar',
            'artist': 'Artista',
            'filePath': '/music/missing-1.mp3',
          },
          {
            'videoId': 'local:dup-1',
            'local': true,
            'title': 'Una cancion local con un titulo muy largo para probar',
            'artist': 'Artista',
            'filePath': localDup.path,
          },
        ],
        missingSongs: [
          {
            'videoId': 'local:cached-missing',
            'local': true,
            'title': 'Una cancion local en cache con un titulo muy largo',
            'artist': 'Artista',
            'filePath': '/music/cached-missing.mp3',
          },
        ],
      );
      final downloads = _FakeDownloadManager(
        ValueNotifier([
          {
            'videoId': 'yt-missing',
            'title': 'Una descarga rota con un titulo muy largo',
            'path': '/music/missing-download.m4a',
            'status': 'DOWNLOADED',
          },
          {
            'videoId': 'yt-failed',
            'title': 'Una descarga fallida',
            'status': 'FAILED',
          },
          {
            'videoId': 'yt-deleted',
            'title': 'Una descarga marcada como borrada',
            'status': 'DELETED',
          },
          {
            'videoId': 'yt-dup',
            'title': 'Una cancion local con un titulo muy largo para probar',
            'artist': 'Artista',
            'path': downloadDup.path,
            'status': 'DOWNLOADED',
          },
        ]),
      );
      final library = _FakeLibraryService({
        'list-1': {
          'title': 'Una lista de reproduccion con un nombre muy largo',
          'songs': [
            {
              'videoId': 'local:missing-1',
              'local': true,
              'title': 'Cancion que falta',
              'filePath': '/music/missing-1.mp3',
            },
          ],
        },
      });
      GetIt.I.registerSingleton<LocalMusicService>(local);
      GetIt.I.registerSingleton<DownloadManager>(downloads);
      GetIt.I.registerSingleton<LibraryService>(library);

      await setPhoneSize(tester);
      await tester.pumpWidget(
        _wrap(const LibraryHealthPage(), locale: Locale(code)),
      );
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(
        find.byKey(const ValueKey('health-remove-broken')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('health-remove-playlist-list-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey(
            'health-remove-missing-local-/music/cached-missing.mp3',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey(
            'health-remove-duplicate-song:una cancion local con un titulo muy largo para probar|artista',
          ),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('player settings page fits large text in $code', (
      tester,
    ) async {
      await GetIt.I.reset();
      final settings = _FakeSettingsManager();
      final mediaPlayer = _FakeMediaPlayer(_item());
      GetIt.I.registerSingleton<SettingsManager>(settings);
      GetIt.I.registerSingleton<MediaPlayer>(mediaPlayer);

      await setPhoneSize(tester);
      await tester.pumpWidget(
        _wrap(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<MediaPlayer>.value(value: mediaPlayer),
              ChangeNotifierProvider<SettingsManager>.value(value: settings),
            ],
            child: const PlayerSettingsPage(),
          ),
          locale: Locale(code),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PlayerSettingsPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('bottom player fits large text in compact width in $code', (
      tester,
    ) async {
      await GetIt.I.reset();
      final mediaPlayer = _FakeMediaPlayer(_item());
      final downloads = _FakeDownloadManager(ValueNotifier([]));
      GetIt.I.registerSingleton<MediaPlayer>(mediaPlayer);
      GetIt.I.registerSingleton<DownloadManager>(downloads);
      GetIt.I.registerSingleton<LocalMusicService>(_FakeLocalMusicService([]));

      await setPhoneSize(tester);
      await tester.pumpWidget(
        _wrap(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<MediaPlayer>.value(value: mediaPlayer),
            ],
            child: const Scaffold(bottomNavigationBar: BottomPlayer()),
          ),
          locale: Locale(code),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();

      expect(find.textContaining('Un titre de chanson'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
