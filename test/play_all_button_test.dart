import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/core/widgets/play_all_button.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:just_audio_background/just_audio_background.dart';

class _FakeMediaPlayer extends ChangeNotifier implements MediaPlayer {
  final List<List> playedAll = [];
  String? lastQueueId;

  @override
  final ValueNotifier<MediaItem?> currentSongNotifier = ValueNotifier(null);

  @override
  final ValueNotifier<String?> activeQueueId = ValueNotifier(null);

  @override
  final ValueNotifier<ButtonState> buttonState = ValueNotifier(
    ButtonState.paused,
  );

  @override
  Future<void> playAll(List songs, {int index = 0, String? queueId}) async {
    playedAll.add(songs);
    lastQueueId = queueId;
    activeQueueId.value = queueId;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

void main() {
  late _FakeMediaPlayer player;

  setUp(() {
    player = _FakeMediaPlayer();
    GetIt.I.registerSingleton<MediaPlayer>(player);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  testWidgets('shows moving bars while this list is playing', (tester) async {
    player.activeQueueId.value = 'playlist:test';
    player.buttonState.value = ButtonState.playing;

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PlayAllButton(
            songs: [],
            queueId: 'playlist:test',
            label: 'Play All',
          ),
        ),
      ),
    );

    expect(find.byType(NowPlayingBars), findsOneWidget);
    expect(find.byKey(const ValueKey('play')), findsNothing);
  });

  testWidgets('shows the play icon when another list is playing', (
    tester,
  ) async {
    player.activeQueueId.value = 'playlist:other';
    player.buttonState.value = ButtonState.playing;

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PlayAllButton(
            songs: [],
            queueId: 'playlist:test',
            label: 'Play All',
          ),
        ),
      ),
    );

    expect(find.byType(NowPlayingBars), findsNothing);
    expect(find.byKey(const ValueKey('play')), findsOneWidget);
  });

  testWidgets('starts the list with its queue id on tap', (tester) async {
    final songs = [
      {'videoId': 'a'},
      {'videoId': 'b'},
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlayAllButton(
            songs: songs,
            queueId: 'playlist:test',
            label: 'Play All',
          ),
        ),
      ),
    );

    await tester.tap(find.text('Play All'));
    await tester.pump();

    expect(player.playedAll, [songs]);
    expect(player.lastQueueId, 'playlist:test');
  });
}
