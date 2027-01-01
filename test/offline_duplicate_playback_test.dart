import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/history_manager.dart';
import 'package:gyawun/services/local_music_service.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/network_status.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';

class _FakeJustAudioPlatform extends JustAudioPlatform {
  final loadedUris = <String>[];
  final players = <String, _FakeAudioPlayerPlatform>{};

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async {
    final player = _FakeAudioPlayerPlatform(request.id, loadedUris);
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
  _FakeAudioPlayerPlatform(super.id, this.loadedUris);

  final List<String> loadedUris;
  final _events = StreamController<PlaybackEventMessage>.broadcast();

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => _events.stream;

  void _collectUris(AudioSourceMessage source) {
    if (source is UriAudioSourceMessage) loadedUris.add(source.uri);
    if (source is ConcatenatingAudioSourceMessage) {
      for (final child in source.children) {
        _collectUris(child);
      }
    }
  }

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    _collectUris(request.audioSourceMessage);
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

class _FakeLocalMusicService extends ChangeNotifier
    implements LocalMusicService {
  _FakeLocalMusicService(this.songs);

  @override
  final List<Map<String, dynamic>> songs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late SettingsManager settings;
  late DownloadManager downloads;
  late HistoryManager history;
  late JustAudioPlatform previousPlatform;
  late _FakeJustAudioPlatform fakePlatform;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-offline-own-test');
    Hive.init('${tempDir.path}/hive');
    previousPlatform = JustAudioPlatform.instance;
    fakePlatform = _FakeJustAudioPlatform();
    JustAudioPlatform.instance = fakePlatform;
    await GetIt.I.reset();
    settings = await SettingsManager.create();
    settings.personalisedContent = false;
    GetIt.I.registerSingleton<SettingsManager>(settings);
    history = await HistoryManager.create();
    GetIt.I.registerSingleton<HistoryManager>(history);
    downloads = await DownloadManager.create();
    GetIt.I.registerSingleton<DownloadManager>(downloads);
    NetworkStatus.debugCheck = () async => [ConnectivityResult.none];
    NetworkStatus.debugChanges = const Stream.empty();
  });

  tearDown(() async {
    NetworkStatus.debugCheck = null;
    NetworkStatus.debugChanges = null;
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

  test('plays a downloaded copy with another video ID when offline', () async {
    final file = File('${tempDir.path}/Blue Moon.m4a');
    await file.writeAsBytes([1, 2, 3]);
    await downloads.setDownloads({
      'yt-old': {
        'videoId': 'yt-old',
        'title': 'Blue Moon',
        'artists': [
          {'name': 'The Tests'},
        ],
        'status': 'DOWNLOADED',
        'path': file.path,
        'playlists': <String, dynamic>{},
      },
    });
    final player = await openPlayer();

    final result = await player.playSong({
      'videoId': 'yt-new',
      'title': 'Blue Moon',
      'artists': [
        {'name': 'The Tests'},
      ],
    });

    expect(result, PlaySongResult.started);
    expect(fakePlatform.loadedUris, isNotEmpty);
    expect(Uri.parse(fakePlatform.loadedUris.last).toFilePath(), file.path);
    await _waitForHistory(history);
  });

  test('plays a local copy with another video ID when offline', () async {
    final file = File('${tempDir.path}/local/My Local Song.mp3');
    await file.parent.create(recursive: true);
    await file.writeAsBytes([1, 2, 3]);
    GetIt.I.registerSingleton<LocalMusicService>(
      _FakeLocalMusicService([
        {
          'videoId': 'local:1',
          'title': 'My Local Song',
          'artist': 'Local Artist',
          'filePath': file.path,
          'subtitle': 'Local Artist',
        },
      ]),
    );
    final player = await openPlayer();

    final result = await player.playSong({
      'videoId': 'yt-local',
      'title': 'my local song',
      'artists': [
        {'name': 'local artist'},
      ],
    });

    expect(result, PlaySongResult.started);
    expect(fakePlatform.loadedUris, isNotEmpty);
    expect(Uri.parse(fakePlatform.loadedUris.last).toFilePath(), file.path);
    await _waitForHistory(history);
  });
}

Future<void> _waitForHistory(HistoryManager history) async {
  for (var i = 0; i < 100 && history.songs.all.isEmpty; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  await Future<void>.delayed(Duration.zero);
}
