import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/network_status.dart';
import 'package:gyawun/services/online_music_service.dart';
import 'package:gyawun/services/playback_state.dart';
import 'package:gyawun/services/remote_music_service.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/utils/song_source.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late SettingsManager settings;
  late JustAudioPlatform previousPlatform;
  late _FakeJustAudioPlatform fakePlatform;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-media-source-test');
    Hive.init('${tempDir.path}/hive');
    previousPlatform = JustAudioPlatform.instance;
    fakePlatform = _FakeJustAudioPlatform();
    JustAudioPlatform.instance = fakePlatform;
    await GetIt.I.reset();
    settings = await SettingsManager.create();
    GetIt.I.registerSingleton<SettingsManager>(settings);
    NetworkStatus.debugCheck = () async => [ConnectivityResult.wifi];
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

  test('plays a free online song without a music server login', () async {
    final player = await openPlayer();
    final song = OnlineTrack(
      source: OnlineSource.audius,
      id: 'abc',
      title: 'Body Rock',
      artist: 'Rova',
      streamUrl: 'https://cdn.audius.test/v1/tracks/abc/stream',
    ).toSong();
    expect(songSourceOf(song), SongSource.online);

    await player.playSong(song);

    final current = player.currentSongNotifier.value;
    expect(current, isNotNull);
    expect(current!.title, 'Body Rock');
    expect(songSourceOf(current.extras), SongSource.online);
    expect(player.songList, hasLength(1));
    expect(
      fakePlatform.loadedUris,
      contains('https://cdn.audius.test/v1/tracks/abc/stream'),
    );
  });

  test('plays an online song after offline playback and app resume', () async {
    NetworkStatus.debugChanges = const Stream.empty();
    final player = await openPlayer();
    final offlineFile = File('${tempDir.path}/offline.mp3');
    await offlineFile.writeAsString('audio');
    final offlineSong = {
      'videoId': 'local:offline',
      'title': 'Offline Song',
      'local': true,
      'filePath': offlineFile.path,
    };
    NetworkStatus.debugCheck = () async => [ConnectivityResult.none];
    expect(await player.playSong(offlineSong), PlaySongResult.started);

    final onlineSong = OnlineTrack(
      source: OnlineSource.audius,
      id: 'online-after-offline',
      title: 'Online Song',
      artist: 'Artist',
      streamUrl: 'https://cdn.audius.test/v1/tracks/online/stream',
    ).toSong();
    // Tapping an online song while offline remembers it for reconnect.
    expect(await player.playSong(onlineSong), PlaySongResult.failed);

    // The network returns while the app is not active. The change stream
    // stays stale, so the resume check must trigger the retry.
    NetworkStatus.debugCheck = () async => [ConnectivityResult.wifi];
    await NetworkStatus.refreshAfterAppResume();

    for (var i = 0; i < 100; i++) {
      if (player.currentSongNotifier.value?.id == onlineSong['videoId']) {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }

    expect(player.currentSongNotifier.value?.title, 'Online Song');
    expect(
      fakePlatform.loadedUris,
      contains('https://cdn.audius.test/v1/tracks/online/stream'),
    );
  });

  test('restores a saved remote server song with a fresh login', () async {
    final service = await RemoteMusicService.create(
      client: MockClient((request) async {
        if (request.url.path == '/rest/ping.view') {
          return http.Response(
            jsonEncode({
              'subsonic-response': {'status': 'ok', 'version': '1.16.1'},
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('', 404);
      }),
      keyFile: File('${tempDir.path}/remote_key.bin'),
    );
    await service.connect(
      serverUrl: 'https://music.test',
      username: 'lester',
      password: 'secret',
    );
    GetIt.I.registerSingleton<RemoteMusicService>(service);

    final song = service.trackToSong(
      const RemoteTrack(
        id: 's1',
        title: 'Server song',
        artist: 'Artist',
        coverUrl: 'https://music.test/rest/getCoverArt.view?id=c1&size=300',
      ),
    );
    final box = await Hive.openBox('PLAYBACK_STATE');
    await box.put('sessions', [
      SavedPlayback(
        songs: [songForStorage(song)],
        index: 0,
        positionMs: 0,
      ).toMap(),
    ]);

    final player = await openPlayer();
    for (var i = 0; i < 50; i++) {
      if (player.currentSongNotifier.value != null) break;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    final current = player.currentSongNotifier.value;
    expect(current, isNotNull);
    expect(current!.title, 'Server song');
    expect(current.extras?['streamUrl'], isNull);
    final loaded = Uri.parse(fakePlatform.loadedUris.last);
    expect(loaded.path, '/rest/stream.view');
    expect(loaded.queryParameters['id'], 's1');
    expect(loaded.queryParameters['u'], 'lester');
    expect(loaded.queryParameters['t'], isNotEmpty);
    final art = current.artUri;
    expect(art, isNotNull);
    expect(art!.queryParameters['u'], 'lester');
    expect(art.queryParameters['t'], isNotEmpty);
    expect(art.queryParameters['id'], 'c1');
  });

  test('does not give the player plain http cover art', () async {
    final player = await openPlayer();
    final blocked = {
      'videoId': 'online:audius:art1',
      'online': 'audius',
      'streamUrl': 'https://cdn.audius.test/v1/tracks/art1/stream',
      'title': 'Art Song',
      'thumbnails': [
        {'url': 'http://img.test/art.jpg'},
      ],
    };
    await player.playSong(blocked);
    expect(player.currentSongNotifier.value?.artUri, isNull);

    final local = {
      'videoId': 'online:audius:art2',
      'online': 'audius',
      'streamUrl': 'https://cdn.audius.test/v1/tracks/art2/stream',
      'title': 'LAN Art Song',
      'thumbnails': [
        {'url': 'http://192.168.1.5/art.jpg'},
      ],
    };
    await player.playSong(local);
    expect(
      player.currentSongNotifier.value?.artUri?.toString(),
      'http://192.168.1.5/art.jpg',
    );
  });
}
