#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

python3 - <<'PY'
import json
import os
import pathlib
import urllib.parse

package_config = pathlib.Path(".dart_tool/package_config.json")


def package_dir(name):
    if not package_config.exists():
        raise SystemExit(
            "patch target missing: .dart_tool/package_config.json "
            "(run flutter pub get first)"
        )
    data = json.loads(package_config.read_text())
    for package in data.get("packages", []):
        if package.get("name") != name:
            continue
        root = package.get("rootUri", "")
        parsed = urllib.parse.urlparse(root)
        if parsed.scheme == "file":
            raw = urllib.parse.unquote(parsed.path)
            if os.name == "nt" and len(raw) > 2 and raw[0] == "/" and raw[2] == ":":
                raw = raw[1:]
            path = pathlib.Path(raw)
        else:
            path = (package_config.parent / urllib.parse.unquote(root)).resolve()
        if path.exists():
            return path
        raise SystemExit(f"patch target missing: {path}")
    raise SystemExit(f"package not found in package_config.json: {name}")


def package_target(name, relative):
    path = package_dir(name) / relative
    if not path.exists():
        raise SystemExit(f"patch target missing: {path}")
    return path


def patch(path, pairs, add_kotlin_plugin=False):
    p = pathlib.Path(path)
    if not p.exists():
        raise SystemExit(f"patch target missing: {p}")
    text = p.read_text()
    original = text
    for old, new in pairs:
        # A new text can contain the old text (an added line) or be contained
        # in it (a removed guard). Check the state that matches both cases
        # first so an applied pair is never applied twice.
        if old in new:
            if new in text:
                continue
            if old in text:
                text = text.replace(old, new)
        elif old in text:
            text = text.replace(old, new)
    if add_kotlin_plugin and 'id("org.jetbrains.kotlin.android")' not in text:
        text = text.replace(
            'plugins {\n    id("com.android.library")',
            'plugins {\n    id("com.android.library")\n    id("org.jetbrains.kotlin.android")',
        )
    # Fail the build if a plugin changed and the patch no longer applies.
    missing = [new for _, new in pairs if new not in text]
    if add_kotlin_plugin and 'id("org.jetbrains.kotlin.android")' not in text:
        missing.append('id("org.jetbrains.kotlin.android")')
    if missing:
        raise SystemExit(
            f"patch failed: {p}\n  new text not found: {missing[0][:100]!r}"
        )
    if text != original:
        p.write_text(text)
        print(f"patched: {p}")
    else:
        print(f"already ok: {p}")


patch(
    package_target("android_file_picker", "android/build.gradle.kts"),
    [
        (
            'classpath("com.android.tools.build:gradle:8.5.2")',
            'classpath("com.android.tools.build:gradle:9.1.1")',
        ),
        (
            'classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:1.8.22")',
            'classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:2.2.20")',
        ),
    ],
)

patch(
    package_target("audio_session", "android/build.gradle.kts"),
    [
        ('val agpVersion = "9.0.1"', 'val agpVersion = "9.1.1"'),
        (
            'if (agpMajor < 9) {\n   apply(plugin = "org.jetbrains.kotlin.android")\n}',
            'apply(plugin = "org.jetbrains.kotlin.android")',
        ),
    ],
)

patch(
    package_target("audiotags", "android/build.gradle"),
    [
        ("ext.kotlin_version = '1.6.10'", "ext.kotlin_version = '2.2.20'"),
        ("com.android.tools.build:gradle:7.1.2", "com.android.tools.build:gradle:9.1.1"),
        ("compileSdkVersion 31", "compileSdkVersion 36"),
        ("minSdkVersion 21", "minSdkVersion 24"),
        ("sourceCompatibility JavaVersion.VERSION_1_8", "sourceCompatibility JavaVersion.VERSION_17"),
        ("targetCompatibility JavaVersion.VERSION_1_8", "targetCompatibility JavaVersion.VERSION_17"),
        ("jvmTarget = '1.8'", "jvmTarget = '17'"),
    ],
)

patch(
    package_target("receive_sharing_intent", "android/build.gradle"),
    [
        ("ext.kotlin_version = '1.9.22'", "ext.kotlin_version = '2.2.20'"),
        ("com.android.tools.build:gradle:7.3.1", "com.android.tools.build:gradle:9.1.1"),
        ("compileSdk 34", "compileSdk 36"),
        ("minSdkVersion 19", "minSdkVersion 24"),
        (
            "    kotlinOptions {\n        jvmTarget = '1.8' // Or JavaVersion.VERSION_1_8\n    }",
            "    compileOptions {\n        sourceCompatibility JavaVersion.VERSION_17\n        targetCompatibility JavaVersion.VERSION_17\n    }\n    kotlinOptions {\n        jvmTarget = '17'\n    }",
        ),
    ],
)

patch(
    package_target("dynamic_color", "android/build.gradle.kts"),
    [("com.android.tools.build:gradle:8.13.1", "com.android.tools.build:gradle:9.1.1")],
    add_kotlin_plugin=True,
)

# The local YouTube stream server can take longer than 5 seconds to resolve
# the first request. Give mpv more time before it gives up.
patch(
    package_target("media_kit", "lib/src/player/native/player/real.dart"),
    [("'network-timeout': '5'", "'network-timeout': '30'")],
)

# just_audio_media_kit adds each queue item and moves it with an index that is
# one past the end. mpv rejects every move and fills the log with errors. Add
# all new items first, then move them only when inserting before the end.
patch(
    package_target("just_audio_media_kit", "lib/mediakit_player.dart"),
    [
        (
            """    // _logger.fine('concatenatingInsertAll(${request.toMap()})');
    for (final source in request.children) {
      await _player.add(_convertAudioSourceIntoMediaKit(source));

      final length = _player.state.playlist.medias.length;

      if (length == 0 || length == 1) continue;

      if (request.index < (length - 1) && request.index >= 0) {
        await _player.move(length, request.index);
      }
    }

    return ConcatenatingInsertAllResponse();""",
            """    // _logger.fine('concatenatingInsertAll(${request.toMap()})');
    final startLength = _player.state.playlist.medias.length;
    for (final source in request.children) {
      await _player.add(_convertAudioSourceIntoMediaKit(source));
    }

    // Move each new item once into place only when inserting before the end.
    if (request.index >= 0 && request.index < startLength) {
      for (var i = 0; i < request.children.length; i++) {
        await _player.move(startLength + i, request.index + i);
      }
    }

    return ConcatenatingInsertAllResponse();""",
        )
    ],
)
# connectivity_plus can stay on [none] after the network changes while Android
# blocks the app in the background. It does not send the restored network when
# the app returns to the foreground, so online pages still say there is no
# connection. Send the network state when Android unblocks the app.
patch(
    package_target(
        "connectivity_plus",
        "android/src/main/java/dev/fluttercommunity/plus/connectivity/ConnectivityBroadcastReceiver.java",
    ),
    [
        (
            """              sendCurrentStatusWithDelay();
            }
          };
      connectivity.getConnectivityManager().registerDefaultNetworkCallback(networkCallback);""",
            """              sendCurrentStatusWithDelay();
            }

            @Override
            @RequiresApi(api = Build.VERSION_CODES.Q)
            public void onBlockedStatusChanged(Network network, boolean blocked) {
              if (!blocked) {
                sendEvent(connectivity.getCapabilitiesFromNetwork(network));
              }
            }
          };
      connectivity.getConnectivityManager().registerDefaultNetworkCallback(networkCallback);""",
        )
    ],
)
# audio_service_mpris handles Play, Pause, Next and Previous over D-Bus but
# has no case for Stop, so the Stop method returns success and does nothing.
# Stop must stop the app player (queue, UI and saved state), not only the
# just_audio_background wrapper. Send a custom action that the app listens for.
patch(
    package_target("audio_service_mpris", "lib/audio_service_mpris.dart"),
    [
        (
            """  AudioHandlerCallbacks? _handlerCallbacks;
  bool _isPlaying = false;""",
            """  AudioHandlerCallbacks? _handlerCallbacks;
  bool _isPlaying = false;
  bool _isStopped = false;""",
        ),
        (
            """  void _listenToSeekStream() {
    _mpris.positionStream.listen((position) {
      if (_handlerCallbacks == null) return;

      _handlerCallbacks!.seek(SeekRequest(position: position));""",
            """  void _listenToSeekStream() {
    _mpris.positionStream.listen((position) {
      if (_handlerCallbacks == null || _isStopped) return;

      _handlerCallbacks!.seek(SeekRequest(position: position));""",
        ),
        (
            """      log('Requested from DBus: $event', name: 'audio_service_mpris');
      if (_handlerCallbacks == null) return;

      switch (event) {""",
            """      log('Requested from DBus: $event', name: 'audio_service_mpris');
      if (_handlerCallbacks == null) return;
      if (_isStopped && event != 'stop') return;

      switch (event) {""",
        ),
        (
            """  void _listenToVolumeStream() {
    _mpris.volumeStream.listen((value) {
      if (_handlerCallbacks == null) return;""",
            """  void _listenToVolumeStream() {
    _mpris.volumeStream.listen((value) {
      if (_handlerCallbacks == null || _isStopped) return;""",
        ),
        (
            """  @override
  Future<void> stopService(StopServiceRequest request) async {
    _mpris.playbackState = 'Stopped';
  }""",
            """  @override
  Future<void> stopService(StopServiceRequest request) async {
    _isStopped = true;
    _isPlaying = false;
    _mpris.playbackState = 'Stopped';
    _mpris.metadata = Metadata(title: 'No title');
  }""",
        ),
        (
            """        case 'playPause':
          _isPlaying
              ? _handlerCallbacks!.pause(const PauseRequest())
              : _handlerCallbacks!.play(const PlayRequest());
      }""",
            """        case 'playPause':
          _isPlaying
              ? _handlerCallbacks!.pause(const PauseRequest())
              : _handlerCallbacks!.play(const PlayRequest());
        case 'stop':
          _handlerCallbacks!.customAction(
            const CustomActionRequest(name: 'mprisStop'),
          );
      }""",
        ),
        (
            """  @override
  Future<void> setState(SetStateRequest request) async {
    _mpris.position = request.state.updatePosition;
    _isPlaying = request.state.playing;
    _mpris.playbackState = _isPlaying ? 'Playing' : 'Paused';
  }""",
            """  @override
  Future<void> setState(SetStateRequest request) async {
    _mpris.position = request.state.updatePosition;
    final stopped =
        request.state.processingState == AudioProcessingStateMessage.idle;
    _isStopped = stopped;
    _isPlaying = request.state.playing && !stopped;
    _mpris.playbackState = stopped
        ? 'Stopped'
        : (_isPlaying ? 'Playing' : 'Paused');
    if (stopped) {
      _mpris.metadata = Metadata(title: 'No title');
    }
  }""",
        ),
    ],
)
# Clear MPRIS capability flags and notify clients when playback stops, so
# controls do not report that a stopped app can still seek or skip tracks.
patch(
    package_target("audio_service_mpris", "lib/mpris.dart"),
    [
        (
            """  set playbackState(String state) {
    if (state == _playbackState) return;

    emitPropertiesChanged(
      "org.mpris.MediaPlayer2.Player",
      changedProperties: {"PlaybackStatus": DBusString(state)},
    );
    _playbackState = state;
  }""",
            """  set playbackState(String state) {
    if (state == _playbackState) return;

    final active = state != 'Stopped';
    emitPropertiesChanged(
      "org.mpris.MediaPlayer2.Player",
      changedProperties: {
        "PlaybackStatus": DBusString(state),
        "CanGoNext": DBusBoolean(active),
        "CanGoPrevious": DBusBoolean(active),
        "CanPlay": DBusBoolean(active),
        "CanPause": DBusBoolean(active),
        "CanSeek": DBusBoolean(active),
      },
    );
    _playbackState = state;
  }""",
        ),
        (
            """  /// Gets value of property org.mpris.MediaPlayer2.Player.CanGoNext
  DBusBoolean getCanGoNext() {
    return const DBusBoolean(true);
  }

  /// Gets value of property org.mpris.MediaPlayer2.Player.CanGoPrevious
  DBusBoolean getCanGoPrevious() {
    return const DBusBoolean(true);
  }

  /// Gets value of property org.mpris.MediaPlayer2.Player.CanPlay
  DBusBoolean getCanPlay() {
    return const DBusBoolean(true);
  }

  /// Gets value of property org.mpris.MediaPlayer2.Player.CanPause
  DBusBoolean getCanPause() {
    return const DBusBoolean(true);
  }

  /// Gets value of property org.mpris.MediaPlayer2.Player.CanSeek
  DBusBoolean getCanSeek() {
    return const DBusBoolean(true);
  }""",
            """  /// Gets value of property org.mpris.MediaPlayer2.Player.CanGoNext
  DBusBoolean getCanGoNext() {
    return DBusBoolean(_playbackState != 'Stopped');
  }

  /// Gets value of property org.mpris.MediaPlayer2.Player.CanGoPrevious
  DBusBoolean getCanGoPrevious() {
    return DBusBoolean(_playbackState != 'Stopped');
  }

  /// Gets value of property org.mpris.MediaPlayer2.Player.CanPlay
  DBusBoolean getCanPlay() {
    return DBusBoolean(_playbackState != 'Stopped');
  }

  /// Gets value of property org.mpris.MediaPlayer2.Player.CanPause
  DBusBoolean getCanPause() {
    return DBusBoolean(_playbackState != 'Stopped');
  }

  /// Gets value of property org.mpris.MediaPlayer2.Player.CanSeek
  DBusBoolean getCanSeek() {
    return DBusBoolean(_playbackState != 'Stopped');
  }""",
        ),
    ],
)
# just_audio_background's handler stop() disposes its player and resets the
# player future, which breaks later Play calls, and its dispose events can
# overwrite MPRIS Stopped with Paused. Add the custom action used by MPRIS
# Stop to notify the app, and ignore play/pause when no player is loaded.
patch(
    package_target(
        "just_audio_background",
        "lib/just_audio_background.dart",
    ),
    [
        (
            """class JustAudioBackground {
  /// Initialise just_audio for background playback. This should be called from""",
            """class JustAudioBackground {
  /// Events sent by handler custom actions and playback events.
  static Stream<dynamic> get customEvents => _audioHandler.customEvent;

  /// Initialise just_audio for background playback. This should be called from""",
        ),
        (
            """  Duration get currentPosition {
    if (_playing &&""",
            """  @override
  Future<dynamic> customAction(String name,
      [Map<String, dynamic>? extras]) async {
    if (name == 'mprisStop') {
      customEvent.add('mprisStop');
      return null;
    }
    return super.customAction(name, extras);
  }

  Duration get currentPosition {

    if (_playing &&""",
        ),
        (
            """  @override
  Future<void> play() async {
    if (_justAudioEvent.processingState == ProcessingStateMessage.completed) {""",
            """  @override
  Future<void> play() async {
    if (_playerCompleter.value == null) return;
    if (_justAudioEvent.processingState == ProcessingStateMessage.completed) {""",
        ),
        (
            """  @override
  Future<void> pause() async {
    _updatePosition();""",
            """  @override
  Future<void> pause() async {
    if (_playerCompleter.value == null) return;
    _updatePosition();""",
        ),
        (
            """  @override
  Future<void> skipToQueueItem(int index) async {
    (await _player).seek(SeekRequest(position: Duration.zero, index: index));
  }""",
            """  @override
  Future<void> skipToQueueItem(int index) async {
    if (_playerCompleter.value == null) return;
    (await _player).seek(SeekRequest(position: Duration.zero, index: index));
  }""",
        ),
        (
            """  @override
  Future<void> seek(Duration position) async =>
      await (await _player).seek(SeekRequest(position: position));""",
            """  @override
  Future<void> seek(Duration position) async {
    if (_playerCompleter.value == null) return;
    await (await _player).seek(SeekRequest(position: position));
  }""",
        ),
        (
            """  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed;
    await (await _player).setSpeed(SetSpeedRequest(speed: speed));
  }""",
            """  @override
  Future<void> setSpeed(double speed) async {
    if (_playerCompleter.value == null) return;
    _speed = speed;
    await (await _player).setSpeed(SetSpeedRequest(speed: speed));
  }""",
        ),
        (
            """  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    _repeatMode = repeatMode;""",
            """  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    if (_playerCompleter.value == null) return;
    _repeatMode = repeatMode;""",
        ),
        (
            """  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    _shuffleMode = shuffleMode;""",
            """  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    if (_playerCompleter.value == null) return;
    _shuffleMode = shuffleMode;""",
        ),
        (
            """  /// Jumps away from the current position by [offset].
  Future<void> _seekRelative(Duration offset) async {
    var newPosition = currentPosition + offset;
    // Make sure we don't jump out of bounds.
    if (newPosition < Duration.zero) newPosition = Duration.zero;
    if (newPosition > currentMediaItem!.duration!) {
      newPosition = currentMediaItem!.duration!;
    }
    // Perform the jump via a seek.
    await (await _player).seek(SeekRequest(position: newPosition));
  }""",
            """  /// Jumps away from the current position by [offset].
  Future<void> _seekRelative(Duration offset) async {
    if (_playerCompleter.value == null) return;
    final duration = currentMediaItem?.duration;
    if (duration == null) return;
    var newPosition = currentPosition + offset;
    // Make sure we don't jump out of bounds.
    if (newPosition < Duration.zero) newPosition = Duration.zero;
    if (newPosition > duration) newPosition = duration;
    // Perform the jump via a seek.
    await (await _player).seek(SeekRequest(position: newPosition));
  }""",
        ),
        (
            """  void _seekContinuously(bool begin, int direction) {
    _seeker?.stop();
    if (begin) {
      _seeker = _Seeker(this, Duration(seconds: 10 * direction),
          const Duration(seconds: 1), currentMediaItem!.duration!)
        ..start();
    }
  }""",
            """  void _seekContinuously(bool begin, int direction) {
    _seeker?.stop();
    if (begin) {
      if (_playerCompleter.value == null) return;
      final duration = currentMediaItem?.duration;
      if (duration == null) return;
      _seeker = _Seeker(this, Duration(seconds: 10 * direction),
          const Duration(seconds: 1), duration)
        ..start();
    }
  }""",
        ),
        (
            """  Future<SetVolumeResponse> customSetVolume(SetVolumeRequest request) async =>
      await (await _player).setVolume(request);""",
            """  Future<SetVolumeResponse> customSetVolume(SetVolumeRequest request) async {
    if (_playerCompleter.value == null) return SetVolumeResponse();
    return await (await _player).setVolume(request);
  }""",
        ),
        (
            """  Future<SetSpeedResponse> customSetSpeed(SetSpeedRequest request) async =>
      await (await _player).setSpeed(request);""",
            """  Future<SetSpeedResponse> customSetSpeed(SetSpeedRequest request) async {
    if (_playerCompleter.value == null) return SetSpeedResponse();
    return await (await _player).setSpeed(request);
  }""",
        ),
        (
            """  Future<SetPitchResponse> customSetPitch(SetPitchRequest request) async =>
      await (await _player).setPitch(request);""",
            """  Future<SetPitchResponse> customSetPitch(SetPitchRequest request) async {
    if (_playerCompleter.value == null) return SetPitchResponse();
    return await (await _player).setPitch(request);
  }""",
        ),
        (
            """  Future<SetSkipSilenceResponse> customSetSkipSilence(
          SetSkipSilenceRequest request) async =>
      await (await _player).setSkipSilence(request);""",
            """  Future<SetSkipSilenceResponse> customSetSkipSilence(
      SetSkipSilenceRequest request) async {
    if (_playerCompleter.value == null) return SetSkipSilenceResponse();
    return await (await _player).setSkipSilence(request);
  }""",
        ),
        (
            """  Future<SeekResponse> customPlayerSeek(SeekRequest request) async =>
      await (await _player).seek(request);""",
            """  Future<SeekResponse> customPlayerSeek(SeekRequest request) async {
    if (_playerCompleter.value == null) return SeekResponse();
    return await (await _player).seek(request);
  }""",
        ),
        (
            """  Future<SetShuffleOrderResponse> customSetShuffleOrder(
      SetShuffleOrderRequest request) async {
    _source = request.audioSourceMessage;""",
            """  Future<SetShuffleOrderResponse> customSetShuffleOrder(
      SetShuffleOrderRequest request) async {
    if (_playerCompleter.value == null) return SetShuffleOrderResponse();
    _source = request.audioSourceMessage;""",
        ),
        (
            """  @override
  Future<void> stop() => _lock.synchronized(() async {
        final player = _playerCompleter.value;
        if (player == null) return;
        _updatePosition();
        customEvent.add(_PlayingEvent(_playing = false));
        _justAudioEvent = _justAudioEvent.copyWith(
          processingState: ProcessingStateMessage.idle,
        );
        _broadcastState();
        _playerCompleter = _ValueCompleter<AudioPlayerPlatform>();
        await _platform.disposePlayer(DisposePlayerRequest(id: player.id));
      });""",
            """  @override
  Future<void> stop() => _lock.synchronized(() async {
        final player = _playerCompleter.value;
        if (player == null) return;
        _updatePosition();
        _seeker?.stop();
        _playing = false;
        customEvent.add(const _PlayingEvent(false));
        _justAudioEvent = _justAudioEvent.copyWith(
          processingState: ProcessingStateMessage.idle,
        );
        index = null;
        _source = null;
        queue.add(<MediaItem>[]);
        mediaItem.add(null);
        _broadcastState();
        _playerCompleter = _ValueCompleter<AudioPlayerPlatform>();
        await _platform.disposePlayer(DisposePlayerRequest(id: player.id));
      });""",
        ),
    ],
)
PY
