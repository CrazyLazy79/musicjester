import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/screens/player/player_page.dart';
import 'package:gyawun/screens/player/widgets/play_pause_button.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/favourites_manager.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/utils/song_thumbnail.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:provider/provider.dart';

/// An [AudioPlayer] that only records the calls the player widgets make.
class _FakeAudioPlayer implements AudioPlayer {
  bool _playing = false;
  final List<String> calls = [];

  @override
  bool get playing => _playing;

  @override
  double get volume => 1.0;

  @override
  double get speed => 1.0;

  @override
  Stream<double> get volumeStream => const Stream<double>.empty();

  @override
  Stream<double> get speedStream => const Stream<double>.empty();

  @override
  Future<void> play() async {
    calls.add('play');
    _playing = true;
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    _playing = false;
  }

  @override
  Future<void> seek(Duration? position, {int? index}) async {
    calls.add('seek');
  }

  @override
  Future<void> seekToPrevious() async {
    calls.add('previous');
  }

  @override
  Future<void> seekToNext() async {
    calls.add('next');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMediaPlayer extends ChangeNotifier implements MediaPlayer {
  _FakeMediaPlayer(this._player);

  final _FakeAudioPlayer _player;
  int loopChanges = 0;
  int timerChanges = 0;

  @override
  final ValueNotifier<MediaItem?> currentSongNotifier = ValueNotifier(null);

  @override
  final ValueNotifier<ButtonState> buttonState = ValueNotifier(
    ButtonState.paused,
  );

  @override
  final ValueNotifier<ProgressBarState> progressBarState = ValueNotifier(
    ProgressBarState(),
  );

  @override
  final ValueNotifier<LoopMode> loopMode = ValueNotifier(LoopMode.off);

  @override
  final ValueNotifier<Duration?> timerDuration = ValueNotifier(null);

  @override
  AudioPlayer get player => _player;

  @override
  Future<void> togglePlayPause() {
    return _player.playing ? _player.pause() : _player.play();
  }

  @override
  void changeLoopMode() {
    loopChanges++;
    loopMode.value = loopMode.value == LoopMode.off
        ? LoopMode.all
        : LoopMode.off;
    notifyListeners();
  }

  @override
  void setTimer(Duration duration) {
    timerChanges++;
  }

  @override
  void cancelTimer() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSettingsManager extends ChangeNotifier implements SettingsManager {
  @override
  ThemeMode get themeMode => ThemeMode.dark;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFavouritesManager implements FavouritesManager {
  final ValueNotifier<int> _changes = ValueNotifier(0);
  int toggles = 0;

  @override
  Listenable get listenable => _changes;

  @override
  bool isFavourite(Map? song) => false;

  @override
  Future<void> addOrRemove(Map? song) async {
    toggles++;
    _changes.value++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDownloadManager implements DownloadManager {
  final ValueNotifier<int> _changes = ValueNotifier(0);
  final List<Object?> requested = [];
  DownloadDuplicate? duplicate;

  @override
  Listenable songListenable(String songId) => _changes;

  @override
  Map? getDownload(String songId) => null;

  @override
  DownloadDuplicate? findDuplicate(Map song) => duplicate;

  @override
  Future<void> downloadSong(Map song) async {
    requested.add(song['videoId']);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

MediaItem _itemFor(Map<String, dynamic> extras, {String? artist}) {
  return MediaItem(
    id: extras['videoId'] as String,
    title: 'Test Song',
    artist: artist,
    extras: extras,
  );
}

const Map<String, dynamic> _youtubeExtras = {
  'videoId': 'yt-1',
  'title': 'Test Song',
  'artists': [
    {'name': 'The Tests'},
  ],
  'thumbnails': [
    {'url': 'https://img.test/a.jpg'},
  ],
};

const Map<String, dynamic> _radioExtras = {
  'videoId': 'radio:uuid-1',
  'radio': true,
  'radioUuid': 'uuid-1',
  'streamUrl': 'https://radio.test/stream',
  'title': 'Test Song',
  'subtitle': 'Test Country',
};

const Map<String, dynamic> _localExtras = {
  'videoId': 'local:abc',
  'local': true,
  'filePath': '/tmp/does-not-matter.mp3',
  'title': 'Test Song',
  'subtitle': 'The Tests',
};

const Map<String, dynamic> _remoteExtras = {
  'videoId': 'remote:jellyfin:trk-1',
  'remote': true,
  'remoteId': 'trk-1',
  'streamUrl': 'https://jelly.test/Audio/trk-1/stream',
  'title': 'Test Song',
  'subtitle': 'The Tests • Album',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  late _FakeAudioPlayer audioPlayer;
  late _FakeMediaPlayer mediaPlayer;
  late _FakeSettingsManager settings;
  late _FakeFavouritesManager favourites;
  late _FakeDownloadManager downloads;

  setUp(() async {
    await GetIt.I.reset();
    audioPlayer = _FakeAudioPlayer();
    mediaPlayer = _FakeMediaPlayer(audioPlayer);
    settings = _FakeSettingsManager();
    favourites = _FakeFavouritesManager();
    downloads = _FakeDownloadManager();
    GetIt.I.registerSingleton<MediaPlayer>(mediaPlayer);
    GetIt.I.registerSingleton<SettingsManager>(settings);
    GetIt.I.registerSingleton<FavouritesManager>(favourites);
    GetIt.I.registerSingleton<DownloadManager>(downloads);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  Widget wrap(Widget child) {
    return MaterialApp(
      locale: const Locale('en'),
      supportedLocales: S.delegate.supportedLocales,
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      theme: ThemeData.dark(useMaterial3: true),
      home: MultiProvider(
        providers: [
          ChangeNotifierProvider<MediaPlayer>.value(value: mediaPlayer),
          ChangeNotifierProvider<SettingsManager>.value(value: settings),
        ],
        child: Scaffold(body: child),
      ),
    );
  }

  Future<void> pumpControls(
    WidgetTester tester,
    MediaItem? song, {
    double height = 760,
    bool isRow = false,
  }) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      wrap(
        Center(
          child: NameAndControls(
            song: song,
            width: 420,
            height: height,
            isRow: isRow,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('player controls by song source', () {
    testWidgets('YouTube song shows favourites, download and more', (
      tester,
    ) async {
      final item = _itemFor(_youtubeExtras, artist: 'The Tests');
      mediaPlayer.currentSongNotifier.value = item;
      await pumpControls(tester, item);

      expect(find.text('Test Song'), findsOneWidget);
      expect(find.text('The Tests'), findsWidgets);
      expect(find.byIcon(CupertinoIcons.heart), findsOneWidget);
      expect(find.byIcon(Icons.download), findsOneWidget);
      expect(find.byIcon(Icons.more_vert), findsOneWidget);
      expect(find.byIcon(Icons.skip_previous), findsOneWidget);
      expect(find.byIcon(Icons.skip_next), findsOneWidget);
      expect(find.byType(PlayPauseButton), findsOneWidget);
    });

    testWidgets('radio song has more options but no favourites or download', (
      tester,
    ) async {
      final item = _itemFor(_radioExtras);
      mediaPlayer.currentSongNotifier.value = item;
      await pumpControls(tester, item);

      expect(find.byIcon(Icons.more_vert), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.heart), findsNothing);
      expect(find.byIcon(Icons.download), findsNothing);
      expect(find.byType(PlayPauseButton), findsOneWidget);
    });

    testWidgets('local song hides source-only buttons', (tester) async {
      final item = _itemFor(_localExtras, artist: 'The Tests');
      mediaPlayer.currentSongNotifier.value = item;
      await pumpControls(tester, item);

      expect(find.byIcon(CupertinoIcons.heart), findsNothing);
      expect(find.byIcon(Icons.download), findsNothing);
      expect(find.byIcon(Icons.more_vert), findsNothing);
      expect(find.byType(PlayPauseButton), findsOneWidget);
    });

    testWidgets('remote song hides source-only buttons', (tester) async {
      final item = _itemFor(_remoteExtras, artist: 'The Tests');
      mediaPlayer.currentSongNotifier.value = item;
      await pumpControls(tester, item);

      expect(find.byIcon(CupertinoIcons.heart), findsNothing);
      expect(find.byIcon(Icons.download), findsNothing);
      expect(find.byIcon(Icons.more_vert), findsNothing);
      expect(find.byIcon(Icons.skip_next), findsOneWidget);
    });

    testWidgets('no song still shows the transport controls', (tester) async {
      await pumpControls(tester, null);

      expect(find.byType(PlayPauseButton), findsOneWidget);
      expect(find.byIcon(Icons.skip_previous), findsOneWidget);
      expect(find.byIcon(Icons.skip_next), findsOneWidget);
      // Buttons that need a song are hidden when playback is empty.
      expect(find.byIcon(Icons.download), findsNothing);
      expect(find.byIcon(CupertinoIcons.heart), findsNothing);
      expect(find.byIcon(Icons.more_vert), findsNothing);
    });
  });

  testWidgets('play and pause button toggles playback', (tester) async {
    await tester.pumpWidget(wrap(const Center(child: PlayPauseButton())));
    await tester.pump();

    await tester.tap(find.byType(PlayPauseButton));
    await tester.pump();
    expect(audioPlayer.calls, ['play']);
    expect(audioPlayer.playing, true);

    await tester.tap(find.byType(PlayPauseButton));
    await tester.pump();
    expect(audioPlayer.calls, ['play', 'pause']);
    expect(audioPlayer.playing, false);
  });

  testWidgets('previous and next buttons seek the player', (tester) async {
    final item = _itemFor(_radioExtras);
    mediaPlayer.currentSongNotifier.value = item;
    await pumpControls(tester, item);

    await tester.tap(find.byIcon(Icons.skip_previous));
    await tester.pump();
    expect(audioPlayer.calls, ['previous']);

    await tester.tap(find.byIcon(Icons.skip_next));
    await tester.pump();
    expect(audioPlayer.calls, ['previous', 'next']);
  });

  testWidgets('repeat button changes the loop mode', (tester) async {
    final item = _itemFor(_radioExtras);
    mediaPlayer.currentSongNotifier.value = item;
    await pumpControls(tester, item);

    expect(mediaPlayer.loopMode.value, LoopMode.off);
    await tester.tap(find.byIcon(Icons.repeat));
    await tester.pump();
    expect(mediaPlayer.loopChanges, 1);
    expect(mediaPlayer.loopMode.value, LoopMode.all);
  });

  testWidgets('favourite button toggles the favourite', (tester) async {
    final item = _itemFor(_youtubeExtras, artist: 'The Tests');
    mediaPlayer.currentSongNotifier.value = item;
    await pumpControls(tester, item);

    await tester.tap(find.byIcon(CupertinoIcons.heart));
    await tester.pump();
    expect(favourites.toggles, 1);
  });

  testWidgets('download button starts a download', (tester) async {
    final item = _itemFor(_youtubeExtras, artist: 'The Tests');
    mediaPlayer.currentSongNotifier.value = item;
    await pumpControls(tester, item);

    await tester.tap(find.byIcon(Icons.download));
    await tester.pump();
    expect(downloads.requested, ['yt-1']);
  });

  testWidgets('download button shows where an existing copy is', (
    tester,
  ) async {
    final item = _itemFor(_youtubeExtras, artist: 'The Tests');
    mediaPlayer.currentSongNotifier.value = item;
    await pumpControls(tester, item);
    downloads.duplicate = const DownloadDuplicate(
      kind: DownloadDuplicateKind.localFiles,
      path: '/music/local/Test Song.mp3',
      videoId: 'local:1',
    );

    await tester.tap(find.byIcon(Icons.download));
    await tester.pump();

    expect(downloads.requested, isEmpty);
    expect(
      find.text('Already in Local files: /music/local/Test Song.mp3'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });

  testWidgets('download button reports a song that is already downloading', (
    tester,
  ) async {
    final item = _itemFor(_youtubeExtras, artist: 'The Tests');
    mediaPlayer.currentSongNotifier.value = item;
    await pumpControls(tester, item);
    downloads.duplicate = const DownloadDuplicate(
      kind: DownloadDuplicateKind.downloading,
      videoId: 'yt-1',
    );

    await tester.tap(find.byIcon(Icons.download));
    await tester.pump();

    expect(downloads.requested, isEmpty);
    expect(
      find.text('This song is already downloading in Downloads.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });

  testWidgets('more button opens the player options sheet', (tester) async {
    final item = _itemFor(_radioExtras);
    mediaPlayer.currentSongNotifier.value = item;
    await pumpControls(tester, item);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Add To Playlist'), findsOneWidget);
    expect(find.text('Sleep Timer'), findsOneWidget);
    expect(find.text('Share'), findsNothing);
    expect(find.text('Play in VLC'), findsNothing);
  });

  testWidgets('YouTube options sheet offers Share', (tester) async {
    final item = _itemFor(_youtubeExtras, artist: 'The Tests');
    mediaPlayer.currentSongNotifier.value = item;
    await pumpControls(tester, item);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Add To Playlist'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
  });

  group('SongThumbnail without a cover', () {
    Future<void> pumpThumbnail(
      WidgetTester tester,
      Map<String, dynamic> song,
    ) async {
      await tester.pumpWidget(
        wrap(Center(child: SongThumbnail(song: song, width: 46, height: 46))),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('radio song uses the radio icon', (tester) async {
      await pumpThumbnail(tester, _radioExtras);
      expect(find.byIcon(Icons.radio), findsOneWidget);
      expect(find.byIcon(Icons.music_note), findsNothing);
    });

    testWidgets('local song without cover uses the music note icon', (
      tester,
    ) async {
      await pumpThumbnail(tester, _localExtras);
      expect(find.byIcon(Icons.music_note), findsOneWidget);
      expect(find.byIcon(Icons.radio), findsNothing);
    });

    testWidgets('public http cover art uses the fallback icon', (tester) async {
      await pumpThumbnail(tester, {
        ..._youtubeExtras,
        'thumbnails': [
          {'url': 'http://example.com/cover.jpg'},
        ],
      });
      expect(find.byIcon(Icons.music_note), findsOneWidget);
      expect(find.byType(CachedNetworkImage), findsNothing);
    });
  });

  testWidgets('play button has a localized semantics label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(wrap(const Center(child: PlayPauseButton())));
    await tester.pump();

    expect(find.bySemanticsLabel('Play'), findsOneWidget);
    handle.dispose();
  });
}
