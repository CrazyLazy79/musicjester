import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/history_manager.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/network_status.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';
import 'package:yt_music/yt_music.dart';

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
  final loadPositions = <Duration?>[];

  void emitPlaybackEvent(PlaybackEventMessage event) => _events.add(event);

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => _events.stream;

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    loadPositions.add(request.initialPosition);
    final duration =
        request.initialPosition != null &&
            request.initialPosition! > const Duration(seconds: 3)
        ? const Duration(seconds: 120)
        : const Duration(seconds: 3);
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
  Future<SeekResponse> seek(SeekRequest request) async {
    _events.add(
      PlaybackEventMessage(
        processingState: ProcessingStateMessage.ready,
        updateTime: DateTime.now(),
        updatePosition: request.position ?? Duration.zero,
        bufferedPosition: request.position ?? Duration.zero,
        duration: const Duration(seconds: 3),
        icyMetadata: null,
        currentIndex: request.index ?? 0,
        androidAudioSessionId: null,
      ),
    );
    return SeekResponse();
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

  @override
  Future<ConcatenatingInsertAllResponse> concatenatingInsertAll(
    ConcatenatingInsertAllRequest request,
  ) async => ConcatenatingInsertAllResponse();

  @override
  Future<ConcatenatingRemoveRangeResponse> concatenatingRemoveRange(
    ConcatenatingRemoveRangeRequest request,
  ) async => ConcatenatingRemoveRangeResponse();

  @override
  Future<ConcatenatingMoveResponse> concatenatingMove(
    ConcatenatingMoveRequest request,
  ) async => ConcatenatingMoveResponse();

  Future<void> close() => _events.close();
}

class _FakeYTMusic extends YTMusic {
  _FakeYTMusic({required this.onNext})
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

  final Future<Map<String, dynamic>> Function(
    String continuation,
    String? playlistId,
  )
  onNext;
  final continuations = <String>[];

  @override
  Future<Map<String, dynamic>> getNextSongList({
    String? videoId,
    String? playlistId,
    String continuation = '',
    String? params,
    bool radio = false,
    bool shuffle = false,
  }) {
    continuations.add(continuation);
    return onNext(continuation, playlistId);
  }
}

class _FakeDownloadManager implements DownloadManager {
  @override
  Map? getDownload(String songId) => null;

  @override
  DownloadDuplicate? findExistingCopy(Map song) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _waitFor(
  bool Function() condition, {
  String reason = 'condition',
  int tries = 400,
}) async {
  for (var i = 0; i < tries; i++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  fail('Timed out waiting for $reason');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late SettingsManager settings;
  late JustAudioPlatform previousPlatform;
  late String fileA;
  late String fileB;
  late String fileC;
  late String fileD;

  Map<String, dynamic> localSong(String name, String path) => {
    'videoId': 'local:$name',
    'title': name.toUpperCase(),
    'local': true,
    'filePath': path,
  };

  Map<String, dynamic> onlineSong(String name) => {
    'videoId': 'online:$name',
    'title': name.toUpperCase(),
    'online': 'audius',
    'streamUrl': 'https://cdn.audius.test/v1/tracks/$name/stream',
  };

  List<String> queueIds(MediaPlayer player) =>
      player.songList.map((source) => (source.tag as MediaItem).id).toList();

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-media-queue-test');
    Hive.init('${tempDir.path}/hive');
    previousPlatform = JustAudioPlatform.instance;
    JustAudioPlatform.instance = _FakeJustAudioPlatform();
    await GetIt.I.reset();
    settings = await SettingsManager.create();
    GetIt.I.registerSingleton<SettingsManager>(settings);
    NetworkStatus.debugCheck = () async => [ConnectivityResult.wifi];

    fileA = '${tempDir.path}/a.mp3';
    fileB = '${tempDir.path}/b.mp3';
    fileC = '${tempDir.path}/c.mp3';
    fileD = '${tempDir.path}/d.mp3';
    for (final file in [fileA, fileB, fileC, fileD]) {
      await File(file).writeAsString('audio');
    }
  });

  tearDown(() async {
    NetworkStatus.debugCheck = null;
    await GetIt.I.reset();
    JustAudioPlatform.instance = previousPlatform;
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  Future<MediaPlayer> openPlayer() async {
    final player = MediaPlayer();
    addTearDown(() async {
      await player.close();
    });
    await player.initialized;
    return player;
  }

  test('loads playlist continuation pages one by one in order', () async {
    final page2 = Completer<Map<String, dynamic>>();
    GetIt.I.registerSingleton<YTMusic>(
      _FakeYTMusic(
        onNext: (continuation, playlistId) {
          if (continuation == '') {
            return Future.value({
              'contents': [localSong('a', fileA)],
              'continuation': 'page2',
            });
          }
          if (continuation == 'page2') return page2.future;
          if (continuation == 'page3') {
            return Future.value({
              'contents': [localSong('c', fileC)],
              'continuation': null,
            });
          }
          return Future.value({'contents': [], 'continuation': null});
        },
      ),
    );
    final ytmusic = GetIt.I<YTMusic>() as _FakeYTMusic;
    final player = await openPlayer();

    await player.startPlaylistSongs({'playlistId': 'PL1'});
    await _waitFor(
      () => ytmusic.continuations.contains('page2'),
      reason: 'page2 request',
    );
    expect(queueIds(player), ['local:a']);

    page2.complete({
      'contents': [localSong('b', fileB), localSong('d', fileD)],
      'continuation': 'page3',
    });
    await _waitFor(
      () => queueIds(player).length == 4,
      reason: 'all playlist pages',
    );

    expect(ytmusic.continuations, ['', 'page2', 'page3']);
    expect(queueIds(player), ['local:a', 'local:b', 'local:d', 'local:c']);
  });

  test(
    'play next playlist pages stay after page one when current song changes',
    () async {
      final fileE = '${tempDir.path}/e.mp3';
      await File(fileE).writeAsString('audio');
      final page2 = Completer<Map<String, dynamic>>();
      GetIt.I.registerSingleton<YTMusic>(
        _FakeYTMusic(
          onNext: (continuation, playlistId) {
            if (continuation == '') {
              return Future.value({
                'contents': [localSong('b', fileB), localSong('c', fileC)],
                'continuation': 'page2',
              });
            }
            if (continuation == 'page2') return page2.future;
            return Future.value({'contents': [], 'continuation': null});
          },
        ),
      );
      final ytmusic = GetIt.I<YTMusic>() as _FakeYTMusic;
      final player = await openPlayer();
      await player.playSong(localSong('a', fileA));
      await _waitFor(
        () => player.currentSongNotifier.value?.id == 'local:a',
        reason: 'first song',
      );
      await player.addToQueue(localSong('z', fileE));
      await _waitFor(
        () => queueIds(player).length == 2,
        reason: 'song after current',
      );

      final next = player.playNext({'playlistId': 'PL1'});
      await _waitFor(
        () => ytmusic.continuations.contains('page2'),
        reason: 'page2 request',
      );
      expect(queueIds(player), ['local:a', 'local:b', 'local:c', 'local:z']);
      await next;

      // Move to the first song of page 1 while page 2 is still loading.
      await player.player.seek(Duration.zero, index: 1);
      await _waitFor(
        () => player.player.currentIndex == 1,
        reason: 'moved to page one song',
      );

      page2.complete({
        'contents': [localSong('d', fileD)],
        'continuation': null,
      });
      await _waitFor(
        () => queueIds(player).length == 5,
        reason: 'page 2 added',
      );
      expect(queueIds(player), [
        'local:a',
        'local:b',
        'local:c',
        'local:d',
        'local:z',
      ]);
    },
  );

  test('drops a continuation page when playback session changes', () async {
    final networkGate = Completer<List<ConnectivityResult>>();
    var networkCalls = 0;
    NetworkStatus.debugCheck = () {
      networkCalls++;
      return networkGate.future;
    };
    GetIt.I.registerSingleton<YTMusic>(
      _FakeYTMusic(
        onNext: (continuation, playlistId) {
          if (continuation == '') {
            return Future.value({
              'contents': [localSong('a', fileA)],
              'continuation': 'page2',
            });
          }
          if (continuation == 'page2') {
            return Future.value({
              'contents': [onlineSong('c')],
              'continuation': 'page3',
            });
          }
          if (continuation == 'page3') {
            return Future.value({
              'contents': [localSong('d', fileD)],
              'continuation': null,
            });
          }
          return Future.value({'contents': [], 'continuation': null});
        },
      ),
    );
    final ytmusic = GetIt.I<YTMusic>() as _FakeYTMusic;
    final player = await openPlayer();

    await player.startPlaylistSongs({'playlistId': 'PL1'});
    await _waitFor(() => networkCalls > 0, reason: 'page2 source loading');

    await player.playSong(localSong('b', fileB));
    await _waitFor(
      () => player.currentSongNotifier.value?.id == 'local:b',
      reason: 'new song',
    );
    networkGate.complete([ConnectivityResult.wifi]);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(queueIds(player), ['local:b']);
    expect(ytmusic.continuations, ['', 'page2']);
  });

  test('logs a failed continuation fetch without an unhandled error', () async {
    GetIt.I.registerSingleton<YTMusic>(
      _FakeYTMusic(
        onNext: (continuation, playlistId) {
          if (continuation == '') {
            return Future.value({
              'contents': [localSong('a', fileA)],
              'continuation': 'bad',
            });
          }
          return Future.error(Exception('playlist page failed'));
        },
      ),
    );
    final ytmusic = GetIt.I<YTMusic>() as _FakeYTMusic;
    final player = await openPlayer();

    await player.startPlaylistSongs({'playlistId': 'PL1'});
    await _waitFor(
      () => ytmusic.continuations.contains('bad'),
      reason: 'failed page request',
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(ytmusic.continuations, ['', 'bad']);
    expect(queueIds(player), ['local:a']);
  });

  test('empty playlist keeps the current queue and does not play it', () async {
    GetIt.I.registerSingleton<YTMusic>(
      _FakeYTMusic(
        onNext: (continuation, playlistId) async {
          return {'contents': [], 'continuation': null};
        },
      ),
    );
    final player = await openPlayer();
    await player.playSong(localSong('a', fileA));
    await _waitFor(
      () => player.currentSongNotifier.value?.id == 'local:a',
      reason: 'first song',
    );

    await player.startPlaylistSongs({'playlistId': 'PL1'});

    expect(queueIds(player), ['local:a']);
  });

  test('failed playlist fetch keeps the current queue', () async {
    GetIt.I.registerSingleton<YTMusic>(
      _FakeYTMusic(
        onNext: (continuation, playlistId) async =>
            throw Exception('playlist failed'),
      ),
    );
    final player = await openPlayer();
    await player.playSong(localSong('a', fileA));
    await _waitFor(
      () => player.currentSongNotifier.value?.id == 'local:a',
      reason: 'first song',
    );

    await player.startPlaylistSongs({'playlistId': 'PL1'});

    expect(queueIds(player), ['local:a']);
  });

  test('empty artist radio keeps the current queue', () async {
    GetIt.I.registerSingleton<YTMusic>(
      _FakeYTMusic(
        onNext: (continuation, playlistId) async {
          return {'contents': [], 'continuation': null};
        },
      ),
    );
    final player = await openPlayer();
    await player.playSong(localSong('a', fileA));
    await _waitFor(
      () => player.currentSongNotifier.value?.id == 'local:a',
      reason: 'first song',
    );

    await player.startRelated({
      'videoId': 'artist-1',
      'title': 'Artist',
    }, isArtist: true);

    expect(queueIds(player), ['local:a']);
  });

  test('empty autofetch keeps the finished queue', () async {
    GetIt.I.registerSingleton<DownloadManager>(_FakeDownloadManager());
    GetIt.I.registerSingleton<HistoryManager>(await HistoryManager.create());
    settings.personalisedContent = false;
    GetIt.I.registerSingleton<YTMusic>(
      _FakeYTMusic(
        onNext: (continuation, playlistId) async {
          return {'contents': [], 'continuation': null};
        },
      ),
    );
    final player = await openPlayer();
    await player.playSong({'videoId': 'yt-1', 'title': 'YT Track'});
    await _waitFor(
      () => player.currentSongNotifier.value?.id == 'yt-1',
      reason: 'YouTube song',
    );
    final platform = (JustAudioPlatform.instance as _FakeJustAudioPlatform)
        .players
        .values
        .single;
    platform.emitPlaybackEvent(
      PlaybackEventMessage(
        processingState: ProcessingStateMessage.completed,
        updateTime: DateTime.now(),
        updatePosition: const Duration(seconds: 3),
        bufferedPosition: const Duration(seconds: 3),
        duration: const Duration(seconds: 3),
        icyMetadata: null,
        currentIndex: 0,
        androidAudioSessionId: null,
      ),
    );
    final ytmusic = GetIt.I<YTMusic>() as _FakeYTMusic;
    await _waitFor(
      () => ytmusic.continuations.isNotEmpty,
      reason: 'autofetch request',
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(queueIds(player), ['yt-1']);
  });

  test('offline recovery resumes at the current position', () async {
    final networkChanges =
        StreamController<List<ConnectivityResult>>.broadcast();
    addTearDown(networkChanges.close);
    final previousChanges = NetworkStatus.debugChanges;
    NetworkStatus.debugChanges = networkChanges.stream;
    addTearDown(() {
      NetworkStatus.debugChanges = previousChanges;
    });
    final reconnects = <void>[];
    final reconnectSub = NetworkStatus.onReconnect.listen(reconnects.add);
    addTearDown(reconnectSub.cancel);
    final player = await openPlayer();
    await player.playSong(localSong('a', fileA));
    await _waitFor(
      () =>
          player.currentSongNotifier.value?.id == 'local:a' &&
          player.currentIndex.value == 0,
      reason: 'first song',
    );
    final platform = (JustAudioPlatform.instance as _FakeJustAudioPlatform)
        .players
        .values
        .single;
    platform.emitPlaybackEvent(
      PlaybackEventMessage(
        processingState: ProcessingStateMessage.ready,
        updateTime: DateTime.now(),
        updatePosition: const Duration(seconds: 42),
        bufferedPosition: const Duration(seconds: 42),
        duration: const Duration(seconds: 60),
        icyMetadata: null,
        currentIndex: 0,
        androidAudioSessionId: null,
      ),
    );
    await _waitFor(
      () => player.player.position >= const Duration(seconds: 42),
      reason: 'position at 42 seconds',
    );

    NetworkStatus.debugCheck = () async => [ConnectivityResult.none];
    platform.emitPlaybackEvent(
      PlaybackEventMessage(
        processingState: ProcessingStateMessage.ready,
        updateTime: DateTime.now(),
        updatePosition: const Duration(seconds: 42),
        bufferedPosition: const Duration(seconds: 42),
        duration: const Duration(seconds: 60),
        icyMetadata: null,
        currentIndex: 0,
        androidAudioSessionId: null,
        errorCode: 1,
        errorMessage: 'offline',
      ),
    );
    await _waitFor(
      () => !player.player.playing,
      reason: 'paused while offline',
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));

    NetworkStatus.debugCheck = () async => [ConnectivityResult.wifi];
    networkChanges.add([ConnectivityResult.wifi]);
    await _waitFor(
      () => reconnects.isNotEmpty,
      reason: 'reconnect event delivered',
    );
    await _waitFor(
      () =>
          player.player.playing &&
          player.player.position >= const Duration(seconds: 42),
      reason: 'reload at the saved position',
      tries: 800,
    );
    // Let the late-error window finish so no timer remains after the test.
    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(
      player.player.position,
      greaterThanOrEqualTo(const Duration(seconds: 42)),
    );
  });

  test(
    'togglePlayPause ignores an empty queue and toggles a loaded song',
    () async {
      final player = await openPlayer();
      await player.togglePlayPause();
      expect(player.player.playing, false);

      await player.playSong(localSong('a', fileA));
      await _waitFor(
        () => player.currentSongNotifier.value?.id == 'local:a',
        reason: 'first song',
      );
      await player.player.pause();
      expect(player.player.playing, false);
      await player.togglePlayPause();
      expect(player.player.playing, true);
      await player.togglePlayPause();
      expect(player.player.playing, false);
    },
  );

  test('playNext and addToQueue keep the active playlist queue id', () async {
    final player = await openPlayer();
    await player.playSong(localSong('a', fileA));
    await _waitFor(
      () => player.currentSongNotifier.value?.id == 'local:a',
      reason: 'first song',
    );
    player.activeQueueId.value = 'playlist:test';

    await player.addToQueue(localSong('b', fileB));
    await _waitFor(() => queueIds(player).length == 2, reason: 'added song');
    expect(player.activeQueueId.value, 'playlist:test');

    await player.playNext(localSong('c', fileC));
    await _waitFor(() => queueIds(player).length == 3, reason: 'next song');
    expect(player.activeQueueId.value, 'playlist:test');
    expect(queueIds(player), ['local:a', 'local:c', 'local:b']);
  });

  test(
    'playSong reports failed when offline and started when playing',
    () async {
      final player = await openPlayer();
      NetworkStatus.debugCheck = () async => [ConnectivityResult.none];
      expect(
        await player.playSong(onlineSong('offline')),
        PlaySongResult.failed,
      );

      NetworkStatus.debugCheck = () async => [ConnectivityResult.wifi];
      expect(
        await player.playSong(localSong('a', fileA)),
        PlaySongResult.started,
      );
      await _waitFor(
        () => player.currentSongNotifier.value?.id == 'local:a',
        reason: 'started song',
      );
    },
  );

  test('playSong reports superseded when a newer song starts', () async {
    final player = await openPlayer();
    final networkGate = Completer<List<ConnectivityResult>>();
    var checks = 0;
    NetworkStatus.debugCheck = () {
      checks++;
      if (checks == 1) return networkGate.future;
      return Future.value([ConnectivityResult.wifi]);
    };

    final first = player.playSong(onlineSong('slow'));
    await _waitFor(() => checks == 1, reason: 'first song waiting for network');
    expect(
      await player.playSong(localSong('b', fileB)),
      PlaySongResult.started,
    );
    networkGate.complete([ConnectivityResult.wifi]);

    expect(await first, PlaySongResult.superseded);
    await _waitFor(
      () => player.currentSongNotifier.value?.id == 'local:b',
      reason: 'newer song playing',
    );
  });

  test('playNext and addToQueue report failures without throwing', () async {
    GetIt.I.registerSingleton<YTMusic>(
      _FakeYTMusic(
        onNext: (continuation, playlistId) async =>
            throw Exception('playlist failed'),
      ),
    );
    final player = await openPlayer();
    await player.playSong(localSong('a', fileA));
    await _waitFor(
      () => player.currentSongNotifier.value?.id == 'local:a',
      reason: 'first song',
    );
    final missing = '${tempDir.path}/missing.mp3';

    await player.addToQueue(localSong('missing-one', missing));
    await player.playNext(localSong('missing-two', missing));
    await player.playNext({'playlistId': 'PL1'});

    expect(queueIds(player), ['local:a']);
  });

  test(
    'drops a queue change that finishes after playback is replaced',
    () async {
      final networkGate = Completer<List<ConnectivityResult>>();
      var networkCalls = 0;
      NetworkStatus.debugCheck = () {
        networkCalls++;
        return networkGate.future;
      };
      final player = await openPlayer();
      await player.playSong(localSong('a', fileA));
      await _waitFor(
        () => player.currentSongNotifier.value?.id == 'local:a',
        reason: 'first song',
      );

      final addFuture = player.addToQueue(onlineSong('c'));
      await _waitFor(() => networkCalls > 0, reason: 'queued song loading');

      await player.playSong(localSong('b', fileB));
      await _waitFor(
        () => player.currentSongNotifier.value?.id == 'local:b',
        reason: 'new song',
      );
      networkGate.complete([ConnectivityResult.wifi]);
      await addFuture;

      expect(queueIds(player), ['local:b']);
    },
  );
}
