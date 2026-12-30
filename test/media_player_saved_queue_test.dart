import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/playback_state.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';

class _FakeJustAudioPlatform extends JustAudioPlatform {
  final players = <String, _FakeAudioPlayerPlatform>{};

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async {
    final player = _FakeAudioPlayerPlatform(request.id);
    players[request.id] = player;
    return player;
  }

  @override
  Future<DisposePlayerResponse> disposePlayer(
    DisposePlayerRequest request,
  ) async {
    final player = players.remove(request.id);
    await player?.close();
    return DisposePlayerResponse();
  }
}

class _FakeAudioPlayerPlatform extends AudioPlayerPlatform {
  _FakeAudioPlayerPlatform(super.id);

  final _events = StreamController<PlaybackEventMessage>.broadcast();

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => _events.stream;

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    const duration = Duration(seconds: 3);
    _events.add(
      PlaybackEventMessage(
        processingState: ProcessingStateMessage.ready,
        updateTime: DateTime.now(),
        updatePosition: request.initialPosition ?? Duration.zero,
        bufferedPosition: request.initialPosition ?? Duration.zero,
        duration: duration,
        icyMetadata: null,
        currentIndex: request.initialIndex ?? 0,
        androidAudioSessionId: null,
      ),
    );
    return LoadResponse(duration: duration);
  }

  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async =>
      SetVolumeResponse();

  @override
  Future<SetSpeedResponse> setSpeed(SetSpeedRequest request) async =>
      SetSpeedResponse();

  @override
  Future<SetPitchResponse> setPitch(SetPitchRequest request) async =>
      SetPitchResponse();

  @override
  Future<SetSkipSilenceResponse> setSkipSilence(
    SetSkipSilenceRequest request,
  ) async => SetSkipSilenceResponse();

  @override
  Future<SetLoopModeResponse> setLoopMode(SetLoopModeRequest request) async =>
      SetLoopModeResponse();

  @override
  Future<SetShuffleModeResponse> setShuffleMode(
    SetShuffleModeRequest request,
  ) async => SetShuffleModeResponse();

  Future<void> close() => _events.close();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late SettingsManager settings;
  late SavedPlayback saved;
  late JustAudioPlatform previousPlatform;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-media-stop-test');
    Hive.init('${tempDir.path}/hive');
    previousPlatform = JustAudioPlatform.instance;
    JustAudioPlatform.instance = _FakeJustAudioPlatform();
    await GetIt.I.reset();
    settings = await SettingsManager.create();
    GetIt.I.registerSingleton<SettingsManager>(settings);

    final firstFile = File('${tempDir.path}/first.mp3');
    final secondFile = File('${tempDir.path}/second.mp3');
    await firstFile.writeAsString('first');
    await secondFile.writeAsString('second');
    saved = SavedPlayback(
      songs: [
        {
          'videoId': 'local:first',
          'title': 'First',
          'local': true,
          'filePath': firstFile.path,
        },
        {
          'videoId': 'local:second',
          'title': 'Second',
          'local': true,
          'filePath': secondFile.path,
        },
      ],
      index: 1,
      positionMs: 5000,
    );
    final box = await Hive.openBox('PLAYBACK_STATE');
    await box.put('sessions', [saved.toMap()]);
  });

  tearDown(() async {
    await GetIt.I.reset();
    JustAudioPlatform.instance = previousPlatform;
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('stop keeps saved queues and they restore after a restart', () async {
    final openPlayers = <MediaPlayer>[];

    Future<void> closePlayer(MediaPlayer player) async {
      if (!openPlayers.remove(player)) return;
      player.dispose();
      await player.player.dispose();
    }

    addTearDown(() async {
      for (final player in List.of(openPlayers)) {
        await closePlayer(player);
      }
    });

    Future<MediaPlayer> openPlayer() async {
      final player = MediaPlayer();
      openPlayers.add(player);
      await player.initialized;
      return player;
    }

    final first = await openPlayer();
    expect(first.currentSongNotifier.value?.id, 'local:second');
    expect(first.savedPlaybacks.single.queueKey, saved.queueKey);

    await first.stop();

    expect(first.savedPlaybacks, hasLength(1));
    expect(first.savedPlaybacks.single.queueKey, saved.queueKey);
    expect(first.currentSongNotifier.value, isNull);
    final stored = (Hive.box('PLAYBACK_STATE').get('sessions') as List)
        .map(SavedPlayback.fromMap)
        .whereType<SavedPlayback>()
        .toList();
    expect(stored, hasLength(1));
    expect(stored.single.queueKey, saved.queueKey);

    await closePlayer(first);
    await GetIt.I.reset();
    GetIt.I.registerSingleton<SettingsManager>(settings);

    final restarted = await openPlayer();
    expect(restarted.savedPlaybacks.single.queueKey, saved.queueKey);
    expect(restarted.currentSongNotifier.value?.id, 'local:second');
    expect(restarted.songList, hasLength(2));
    expect(restarted.currentIndex.value, 1);
  });
}
