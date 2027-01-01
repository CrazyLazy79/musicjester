import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/screens/player/player_page.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:yt_music/ytmusic.dart';

class _FakeMediaPlayer extends ChangeNotifier implements MediaPlayer {
  bool playFails = false;

  @override
  Future<PlaySongResult> playSong(Map<String, dynamic> song) async {
    if (playFails) return PlaySongResult.failed;
    currentSongNotifier.value = MediaItem(
      id: song['videoId']?.toString() ?? 'song',
      title: song['title']?.toString() ?? 'Song',
    );
    return PlaySongResult.started;
  }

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
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSettingsManager extends ChangeNotifier implements SettingsManager {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeYTMusic implements YTMusic {
  int calls = 0;
  Completer<Map<String, dynamic>?>? pending;
  bool fail = true;
  bool returnSong = false;

  @override
  Future<Map<String, dynamic>?> getSongDetails(String videoId) {
    calls++;
    if (pending != null) return pending!.future;
    if (fail) return Future.error(Exception('offline'));
    if (returnSong) {
      return Future.value({'videoId': videoId, 'title': 'Shared Song'});
    }
    return Future.value(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  late _FakeYTMusic ytMusic;
  late _FakeMediaPlayer player;

  setUp(() async {
    await GetIt.I.reset();
    ytMusic = _FakeYTMusic();
    player = _FakeMediaPlayer();
    GetIt.I.registerSingleton<MediaPlayer>(player);
    GetIt.I.registerSingleton<SettingsManager>(_FakeSettingsManager());
    GetIt.I.registerSingleton<YTMusic>(ytMusic);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  Widget app(Widget child) {
    return MaterialApp(
      locale: const Locale('en'),
      supportedLocales: S.delegate.supportedLocales,
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: Scaffold(body: child),
    );
  }

  testWidgets('shared link shows an error and can retry', (tester) async {
    await tester.pumpWidget(app(const PlayerPage(videoId: 'missing-id')));
    await tester.pump();
    await tester.pump();

    expect(find.text('Could not load this song.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(ytMusic.calls, 1);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();

    expect(ytMusic.calls, 2);
    expect(find.text('Could not load this song.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shared link shows an error when playback fails', (tester) async {
    ytMusic.fail = false;
    ytMusic.returnSong = true;
    player.playFails = true;

    await tester.pumpWidget(app(const PlayerPage(videoId: 'song-id')));
    await tester.pump();
    await tester.pump();

    expect(find.text('Could not load this song.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('closing the player while a link loads does not throw', (
    tester,
  ) async {
    final completer = Completer<Map<String, dynamic>?>();
    ytMusic.pending = completer;

    await tester.pumpWidget(app(const PlayerPage(videoId: 'slow-id')));
    await tester.pump();

    await tester.pumpWidget(app(const SizedBox()));
    completer.complete(null);
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
