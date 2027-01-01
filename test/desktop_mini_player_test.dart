import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/screens/shell/widgets/desktop_mini_player.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/local_music_service.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/desktop_window_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

class _FakeAudioPlayer implements AudioPlayer {
  @override
  bool playing = false;
  final List<String> calls = [];
  final List<Duration> seeks = [];
  @override
  Future<void> play() async {
    playing = true;
    calls.add('play');
  }

  @override
  Future<void> pause() async {
    playing = false;
    calls.add('pause');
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
  Future<void> seek(Duration? position, {int? index}) async {
    if (position != null) seeks.add(position);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMediaPlayer extends ChangeNotifier implements MediaPlayer {
  _FakeMediaPlayer(MediaItem? item) : currentSongNotifier = ValueNotifier(item);
  final _FakeAudioPlayer _player = _FakeAudioPlayer();

  @override
  final ValueNotifier<MediaItem?> currentSongNotifier;

  @override
  final ValueNotifier<ButtonState> buttonState = ValueNotifier(
    ButtonState.paused,
  );

  @override
  final ValueNotifier<ProgressBarState> progressBarState = ValueNotifier(
    ProgressBarState(
      current: const Duration(seconds: 45),
      total: const Duration(minutes: 4, seconds: 10),
    ),
  );

  @override
  AudioPlayer get player => _player;

  @override
  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDownloadManager implements DownloadManager {
  @override
  Map? getDownload(String songId) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLocalMusicService extends ChangeNotifier
    implements LocalMusicService {
  @override
  List<Map<String, dynamic>> get songs => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StatefulHostChild extends StatefulWidget {
  const _StatefulHostChild();

  @override
  State<_StatefulHostChild> createState() => _StatefulHostChildState();
}

class _StatefulHostChildState extends State<_StatefulHostChild> {
  final controller = TextEditingController();
  final scroll = ScrollController();

  @override
  void dispose() {
    controller.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          TextField(key: const ValueKey('host-text'), controller: controller),
          Expanded(
            child: ListView.builder(
              key: const ValueKey('host-list'),
              controller: scroll,
              itemCount: 100,
              itemBuilder: (context, index) =>
                  SizedBox(height: 48, child: Text('Item $index')),
            ),
          ),
        ],
      ),
    );
  }
}

void main() {
  late _FakeMediaPlayer player;

  setUp(() async {
    await GetIt.I.reset();
    player = _FakeMediaPlayer(
      const MediaItem(
        id: 'song-1',
        title: 'Compact Song',
        artist: 'Compact Artist',
        duration: Duration(minutes: 4, seconds: 10),
        extras: {
          'videoId': 'yt-1',
          'title': 'Compact Song',
          'artists': [
            {'name': 'Compact Artist'},
          ],
        },
      ),
    );
    GetIt.I.registerSingleton<MediaPlayer>(player);
    GetIt.I.registerSingleton<DownloadManager>(_FakeDownloadManager());
    GetIt.I.registerSingleton<LocalMusicService>(_FakeLocalMusicService());
  });

  tearDown(() async {
    DesktopWindowService.instance.miniMode.value = false;
    await GetIt.I.reset();
  });

  Widget wrap() {
    return MaterialApp(
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      theme: ThemeData.dark(useMaterial3: true),
      home: const Scaffold(body: DesktopMiniPlayer()),
    );
  }

  testWidgets('keeps screen state when entering and leaving mini mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        theme: ThemeData.dark(useMaterial3: true),
        home: const MiniPlayerHost(child: _StatefulHostChild()),
      ),
    );
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('host-text')), 'blue');
    final before = tester.state<_StatefulHostChildState>(
      find.byType(_StatefulHostChild),
    );
    before.scroll.jumpTo(240);
    await tester.pump();
    expect(before.scroll.offset, greaterThan(0));

    DesktopWindowService.instance.miniMode.value = true;
    await tester.pump();
    expect(find.byKey(const ValueKey('desktop-mini-player')), findsOneWidget);
    expect(find.byKey(const ValueKey('host-text')), findsNothing);

    DesktopWindowService.instance.miniMode.value = false;
    await tester.pump();
    expect(find.byKey(const ValueKey('desktop-mini-player')), findsNothing);
    final after = tester.state<_StatefulHostChildState>(
      find.byType(_StatefulHostChild),
    );
    expect(after, same(before));
    expect(after.controller.text, 'blue');
    expect(after.scroll.offset, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows compact controls and seeks in a small window', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 180));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(wrap());
    await tester.pump();

    expect(find.byKey(const ValueKey('desktop-mini-player')), findsOneWidget);
    expect(find.text('Compact Song'), findsOneWidget);
    expect(find.text('Compact Artist'), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-previous')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('mini-player-play-pause')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('mini-player-next')), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-seek')), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-toggle')), findsOneWidget);
    expect(find.text('00:45'), findsOneWidget);
    expect(find.text('04:10'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final audio = player.player as _FakeAudioPlayer;
    await tester.tap(find.byKey(const ValueKey('mini-player-play-pause')));
    expect(audio.calls, ['play']);
    player.buttonState.value = ButtonState.playing;
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('mini-player-play-pause')));
    expect(audio.calls, ['play', 'pause']);

    await tester.tap(find.byKey(const ValueKey('mini-player-previous')));
    await tester.tap(find.byKey(const ValueKey('mini-player-next')));
    expect(audio.calls, ['play', 'pause', 'previous', 'next']);

    var slider = tester.widget<Slider>(
      find.byKey(const ValueKey('mini-player-seek')),
    );
    expect(slider.value, 45000);
    expect(slider.max, 250000);
    slider.onChanged!(120000);
    await tester.pump();
    slider = tester.widget<Slider>(
      find.byKey(const ValueKey('mini-player-seek')),
    );
    expect(slider.value, 120000);
    slider.onChangeEnd!(120000);
    await tester.pump();
    expect(audio.seeks, [const Duration(seconds: 120)]);
  });

  testWidgets('fits in a small window with large text', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 180));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: wrap(),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('desktop-mini-player')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a placeholder and exit button without a song', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 180));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    player.currentSongNotifier.value = null;
    await tester.pumpWidget(wrap());
    await tester.pump();
    expect(find.byKey(const ValueKey('desktop-mini-player')), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-toggle')), findsOneWidget);
    expect(find.byIcon(Icons.music_note_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
