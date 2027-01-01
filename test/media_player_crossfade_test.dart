import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';

class _FakeJustAudioPlatform extends JustAudioPlatform {
  final players = <String, _FakeAudioPlayerPlatform>{};
  final volumeCalls = <double>[];
  Completer<void>? holdVolume;
  double? heldVolume;

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async {
    final player = _FakeAudioPlayerPlatform(request.id, this);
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
  _FakeAudioPlayerPlatform(super.id, this._platform);

  final _FakeJustAudioPlatform _platform;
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
  Future<PlayResponse> play(PlayRequest request) async => PlayResponse();

  @override
  Future<PauseResponse> pause(PauseRequest request) async => PauseResponse();

  @override
  Future<SeekResponse> seek(SeekRequest request) async => SeekResponse();

  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async {
    _platform.volumeCalls.add(request.volume);
    final gate = _platform.holdVolume;
    if (gate != null && (request.volume - 0.8).abs() < 0.0001) {
      _platform.holdVolume = null;
      _platform.heldVolume = request.volume;
      await gate.future;
    }
    return SetVolumeResponse();
  }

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

Future<void> _waitFor(
  bool Function() condition, {
  String reason = 'condition',
  int tries = 600,
}) async {
  for (var i = 0; i < tries; i++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('Timed out waiting for $reason');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late SettingsManager settings;
  late _FakeJustAudioPlatform fakePlatform;
  late JustAudioPlatform previousPlatform;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-media-fade-test');
    Hive.init('${tempDir.path}/hive');
    previousPlatform = JustAudioPlatform.instance;
    fakePlatform = _FakeJustAudioPlatform();
    JustAudioPlatform.instance = fakePlatform;
    await GetIt.I.reset();
    settings = await SettingsManager.create();
    settings.crossfadeSeconds = 2;
    GetIt.I.registerSingleton<SettingsManager>(settings);
  });

  tearDown(() async {
    await GetIt.I.reset();
    JustAudioPlatform.instance = previousPlatform;
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('old fade completion does not clear a newer fade', () async {
    final player = MediaPlayer();
    addTearDown(() async {
      player.cancelCrossfade();
      await player.close();
    });
    await player.initialized;

    final audioFile = File('${tempDir.path}/a.mp3');
    await audioFile.writeAsString('audio');
    await player.playSong({
      'videoId': 'local:a',
      'title': 'A',
      'local': true,
      'filePath': audioFile.path,
    });
    await _waitFor(
      () => player.currentSongNotifier.value?.id == 'local:a',
      reason: 'test song',
    );

    final gate = Completer<void>();
    fakePlatform.holdVolume = gate;
    player.debugStartFadeIn(0.8);
    await _waitFor(
      () => fakePlatform.heldVolume != null,
      reason: 'last step of the first fade',
    );

    player.debugStartFadeIn(0.4);
    expect(player.debugFadeInBaseVolume, 0.4);
    expect(player.debugHasFadeInTimer, isTrue);

    gate.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(player.debugFadeInBaseVolume, 0.4);
    expect(player.debugHasFadeInTimer, isTrue);
    player.cancelCrossfade();
    expect(player.debugFadeInBaseVolume, isNull);
    expect(player.debugHasFadeInTimer, isFalse);
  });
}
