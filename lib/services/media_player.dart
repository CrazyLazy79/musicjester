import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/yt_audio_stream.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:rxdart/rxdart.dart';
import 'package:yt_music/ytmusic.dart';

import '../utils/add_history.dart';
import '../utils/song_source.dart';
import 'app_logger.dart';
import 'bottom_message.dart';
import 'crossfade.dart';
import 'network_status.dart';
import 'playback_recovery.dart';
import 'playback_session_store.dart';
import 'playback_state.dart';
import 'scrobble_tracker.dart';
import 'settings_manager.dart';
import 'sleep_timer.dart';

class MediaPlayer extends ChangeNotifier {
  late final AudioPlayer _player;

  final _loudnessEnhancer = AndroidLoudnessEnhancer();
  AndroidEqualizer? _equalizer;
  AndroidEqualizerParameters? _equalizerParams;

  List<IndexedAudioSource> _songList = [];
  final ValueNotifier<MediaItem?> _currentSongNotifier = ValueNotifier(null);
  final ValueNotifier<int?> _currentIndex = ValueNotifier(null);
  final ValueNotifier<ButtonState> _buttonState = ValueNotifier(
    ButtonState.loading,
  );
  late final SleepTimer _sleepTimer;

  final ValueNotifier<LoopMode> _loopMode = ValueNotifier(LoopMode.off);
  final ValueNotifier<String?> _activeQueueId = ValueNotifier(null);

  final ValueNotifier<ProgressBarState> _progressBarState = ValueNotifier(
    ProgressBarState(),
  );

  bool _shuffleModeEnabled = false;

  Object? _activeSession;
  final ScrobbleTracker _scrobble = ScrobbleTracker();

  final PlaybackSessionStore _sessionStore = PlaybackSessionStore();
  List<SavedPlayback> _savedSessions = [];
  List<SavedPlayback> _pendingSavedPlaybacks = [];
  DateTime _lastSavedAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _recovering = false;
  bool _suppressHistory = false;
  String? _prefetchedNextVideoId;
  String? _latePrefetchVideoId;
  Map<String, dynamic>? _pendingSongRetry;
  Object? _pendingSongSession;
  _PendingQueueRetry? _pendingQueueRetry;
  double? _fadeOutBaseVolume;
  double? _fadeInBaseVolume;
  Timer? _fadeInTimer;
  Timer? _statsTimer;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _disposed = false;
  late final Future<void> _initialized;

  MediaPlayer() {
    if (Platform.isAndroid) {
      _equalizer = AndroidEqualizer();
    }
    final AudioPipeline pipeline = AudioPipeline(
      androidAudioEffects: [
        if (Platform.isAndroid && _equalizer != null) _equalizer!,
        _loudnessEnhancer,
      ],
    );
    // Start sooner on Android and keep a larger forward buffer for streams.
    const audioLoadConfiguration = AudioLoadConfiguration(
      androidLoadControl: AndroidLoadControl(
        minBufferDuration: Duration(seconds: 10),
        maxBufferDuration: Duration(seconds: 50),
        bufferForPlaybackDuration: Duration(milliseconds: 1000),
        bufferForPlaybackAfterRebufferDuration: Duration(seconds: 3),
        backBufferDuration: Duration(seconds: 5),
      ),
    );
    _player = AudioPlayer(
      audioPipeline: pipeline,
      audioLoadConfiguration: audioLoadConfiguration,
    );

    GetIt.I.registerSingleton<AndroidLoudnessEnhancer>(_loudnessEnhancer);
    if (Platform.isAndroid && _equalizer != null) {
      GetIt.I.registerSingleton<AndroidEqualizer>(_equalizer!);
    }

    _sleepTimer = SleepTimer(
      readVolume: () => _player.volume,
      setVolume: _player.setVolume,
      pause: _player.pause,
      onTick: notifyListeners,
    );
    _listen(
      NetworkStatus.onReconnect,
      (_) => unawaited(_retryAfterReconnect()),
      onError: (_) {},
    );
    _initialized = _init();
  }

  /// Completes when startup loading and saved queue restore are done.
  @visibleForTesting
  Future<void> get initialized => _initialized;

  StreamSubscription<T> _listen<T>(
    Stream<T> stream,
    void Function(T value) onData, {
    Function? onError,
  }) {
    final subscription = stream.listen(onData, onError: onError);
    if (_disposed) {
      unawaited(subscription.cancel());
    } else {
      _subscriptions.add(subscription);
    }
    return subscription;
  }

  AudioPlayer get player => _player;
  List<IndexedAudioSource> get songList => List.unmodifiable(_songList);
  ValueNotifier<MediaItem?> get currentSongNotifier => _currentSongNotifier;
  ValueNotifier<int?> get currentIndex => _currentIndex;
  ValueNotifier<ButtonState> get buttonState => _buttonState;
  ValueNotifier<ProgressBarState> get progressBarState => _progressBarState;
  bool get shuffleModeEnabled => _shuffleModeEnabled;
  ValueNotifier<LoopMode> get loopMode => _loopMode;

  /// ID of the list that started the current queue (for example a playlist
  /// page). Null when another source started the queue.
  ValueNotifier<String?> get activeQueueId => _activeQueueId;
  ValueNotifier<Duration?> get timerDuration => _sleepTimer.duration;
  SavedPlayback? get pendingSavedPlayback =>
      _pendingSavedPlaybacks.isEmpty ? null : _pendingSavedPlaybacks.first;
  List<SavedPlayback> get pendingSavedPlaybacks =>
      List.unmodifiable(_pendingSavedPlaybacks);
  List<SavedPlayback> get savedPlaybacks => List.unmodifiable(_savedSessions);
  Object _startSession() {
    _clearPendingRetries();
    _activeQueueId.value = null;
    _cancelCrossfade();
    return _activeSession = Object();
  }

  void _clearPendingRetries() {
    _pendingSongRetry = null;
    _pendingSongSession = null;
    _pendingQueueRetry = null;
  }

  void _rememberPendingSong(Map<String, dynamic> song, Object session) {
    if (songSourceOf(song) == SongSource.local) return;
    _pendingSongRetry = Map<String, dynamic>.from(song);
    _pendingSongSession = session;
  }

  Future<void> _retryAfterReconnect() async {
    if (_recovering || await NetworkStatus.isOffline()) return;
    final queueRetry = _pendingQueueRetry;
    if (queueRetry != null) {
      _pendingQueueRetry = null;
      await _recoverPlayback(songs: queueRetry.songs, index: queueRetry.index);
      return;
    }
    final song = _pendingSongRetry;
    final session = _pendingSongSession;
    if (song == null || session == null) return;
    _pendingSongRetry = null;
    _pendingSongSession = null;
    if (!_isSessionValid(session)) return;
    await _playPendingSong(song, session);
  }

  Future<void> _playPendingSong(
    Map<String, dynamic> song,
    Object session,
  ) async {
    try {
      _warmSong(Map<String, dynamic>.from(song));
      final source = await _getAudioSource(Map<String, dynamic>.from(song));
      if (!_isSessionValid(session)) return;
      await _player.setAudioSources([source]);
      if (!_isSessionValid(session)) return;
      await _player.play();
      _showPlaybackMessage(
        'Back online. Playing "${song['title'] ?? 'this track'}".',
      );
    } on OfflinePlaybackException {
      _rememberPendingSong(song, session);
    } catch (e, s) {
      if (!_isSessionValid(session)) return;
      if (await NetworkStatus.isOffline()) {
        _rememberPendingSong(song, session);
        return;
      }
      AppLogger.error(
        'playback',
        'Could not reload "${song['title']}" after reconnect',
        error: e,
        stackTrace: s,
      );
      _rememberPendingSong(song, session);
    }
  }

  Duration get _crossfadeDuration =>
      Duration(seconds: GetIt.I<SettingsManager>().crossfadeSeconds);

  /// Stops a running fade and puts the volume back to the user's level.
  void cancelCrossfade() => _cancelCrossfade();

  void _cancelCrossfade() {
    _fadeInTimer?.cancel();
    _fadeInTimer = null;
    final base = _fadeOutBaseVolume ?? _fadeInBaseVolume;
    _fadeOutBaseVolume = null;
    _fadeInBaseVolume = null;
    if (base != null) unawaited(_player.setVolume(base));
  }

  /// Fades the ending track down during the last seconds set in the
  /// crossfade setting. The next track starts the fade-in.
  void _handleCrossfade(Duration position) {
    final fade = _crossfadeDuration;
    if (fade <= Duration.zero) {
      if (_fadeOutBaseVolume != null) _cancelCrossfade();
      return;
    }
    if (!_player.playing ||
        _loopMode.value == LoopMode.one ||
        !_player.hasNext) {
      return;
    }
    final total = _progressBarState.value.total;
    if (total <= Duration.zero) return;
    final remaining = total - position;
    if (remaining > fade) {
      // The user seeked back out of the fade zone. Restore the volume.
      if (_fadeOutBaseVolume != null) _cancelCrossfade();
      return;
    }
    if (remaining <= Duration.zero) return;
    final base = _fadeOutBaseVolume ??= _player.volume;
    final target = fadeVolume(
      baseVolume: base,
      remaining: remaining,
      fadeDuration: fade,
    );
    if ((_player.volume - target).abs() > 0.01) {
      unawaited(_player.setVolume(target));
    }
  }

  /// Raises the volume of the new track from zero after a fade-out.
  void _startFadeIn(double baseVolume) {
    _fadeInTimer?.cancel();
    final fade = _crossfadeDuration;
    if (fade <= Duration.zero) {
      _fadeInBaseVolume = null;
      unawaited(_player.setVolume(baseVolume));
      return;
    }
    const stepMs = 100;
    final steps = (fade.inMilliseconds / stepMs).ceil();
    _fadeInBaseVolume = baseVolume;
    var step = 0;
    unawaited(
      _player.setVolume(
        fadeInVolume(
          baseVolume: baseVolume,
          elapsedMs: 0,
          durationMs: fade.inMilliseconds,
        ),
      ),
    );
    _fadeInTimer = Timer.periodic(const Duration(milliseconds: stepMs), (
      timer,
    ) async {
      step++;
      final volume = fadeInVolume(
        baseVolume: baseVolume,
        elapsedMs: step * stepMs,
        durationMs: fade.inMilliseconds,
      );
      await _player.setVolume(volume);
      if (step >= steps) {
        timer.cancel();
        _fadeInTimer = null;
        _fadeInBaseVolume = null;
      }
    });
  }

  bool _isSessionValid(Object? session) => _activeSession == session;

  Stream<
    ({
      List<IndexedAudioSource>? sequence,
      int? currentIndex,
      MediaItem? currentItem,
    })
  >
  get currentTrackStream =>
      Rx.combineLatest2<
        List<IndexedAudioSource>?,
        int?,
        ({
          List<IndexedAudioSource>? sequence,
          int? currentIndex,
          MediaItem? currentItem,
        })
      >(_player.sequenceStream, _player.currentIndexStream, (
        sequence,
        currentIndex,
      ) {
        MediaItem? currentItem;
        if (sequence != null &&
            currentIndex != null &&
            currentIndex >= 0 &&
            currentIndex < sequence.length) {
          final tag = sequence[currentIndex].tag;
          if (tag is MediaItem) currentItem = tag;
        }
        return (
          sequence: sequence,
          currentIndex: currentIndex,
          currentItem: currentItem,
        );
      });

  Future<void> _init() async {
    await _loadLoudnessEnhancer();
    await _loadEqualizer();
    if (_disposed) return;

    // Start with an empty queue
    await _player.setAudioSources([]);
    if (_disposed) return;

    _listenToChangesInPlaylist();
    _listenToPlaybackState();
    _listenToCurrentPosition();
    _listenToBufferedPosition();
    _listenToTotalDuration();
    _listenToChangesInSong();
    _listenToShuffle();
    _listenToAutofetch();
    unawaited(_listenToInterruptions());
    await _loadPlaybackState();
    if (_disposed) return;

    _statsTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (_disposed) return;
      final current = currentSongNotifier.value;
      if (current != null &&
          songSourceOf(current.extras).countsPlayStats &&
          _player.playing) {
        GetIt.I<YTMusic>().addPlayingStats(current.id, _player.position);
      }
    });
  }

  Future<void> _listenToInterruptions() async {
    if (Platform.isLinux || Platform.isWindows) return;
    try {
      final session = await AudioSession.instance;
      if (_disposed) return;
      await session.configure(const AudioSessionConfiguration.music());
      if (_disposed) return;
      _listen(session.interruptionEventStream, (event) {
        if (event.begin) {
          _player.pause();
        } else if (event.type == AudioInterruptionType.pause) {
          _player.play();
        }
      });
      _listen(session.becomingNoisyEventStream, (_) {
        _player.pause();
      });
    } catch (e) {
      AppLogger.error(
        'playback',
        'Could not set audio focus handling',
        error: e,
      );
    }
  }

  Future<void> _loadPlaybackState() async {
    final sessions = await _sessionStore.load();
    if (_disposed || sessions.isEmpty) return;
    _savedSessions = sessions;
    _pendingSavedPlaybacks = List.of(sessions);
    notifyListeners();
    final latest = SavedPlayback.latestToRestore(sessions);
    if (latest == null) return;
    _pendingSavedPlaybacks.clear();
    final restored = await _loadSavedPlayback(latest, play: false);
    if (_disposed) return;
    _showPlaybackMessage(
      restored
          ? 'Restored saved queue.'
          : 'Could not restore the saved queue. It is kept in Saved queues.',
    );
    notifyListeners();
  }

  Future<void> _storeSavedSessions() => _sessionStore.save(_savedSessions);

  void _savePlaybackState({bool force = false, int? positionMs}) {
    if (_sessionStore.box == null) return;
    final songs = _queueSongs();
    final index = _currentIndex.value;
    if (songs == null || index == null || index < 0 || index >= songs.length) {
      return;
    }
    // Only songs that can be resumed later are saved.
    if (!canSavePlaybackQueue(songs)) return;
    final now = DateTime.now();
    if (!force && now.difference(_lastSavedAt) < const Duration(seconds: 5)) {
      return;
    }
    _lastSavedAt = now;
    final saved = SavedPlayback(
      songs: songs,
      index: index,
      positionMs: positionMs ?? _player.position.inMilliseconds,
    );
    _savedSessions.removeWhere((session) => session.queueKey == saved.queueKey);
    _savedSessions.insert(0, saved);
    if (_savedSessions.length > 5) {
      _savedSessions = _savedSessions.sublist(0, 5);
    }
    unawaited(_storeSavedSessions());
  }

  /// Hides the startup prompt but keeps saved queues for later.
  void dismissSavedPlaybackPrompt() {
    _pendingSavedPlaybacks.clear();
    notifyListeners();
  }

  Future<void> forgetSavedPlayback(SavedPlayback saved) async {
    _savedSessions.removeWhere((session) => session.queueKey == saved.queueKey);
    _pendingSavedPlaybacks.removeWhere(
      (session) => session.queueKey == saved.queueKey,
    );
    await _storeSavedSessions();
    notifyListeners();
  }

  Future<void> resumeSavedPlayback([SavedPlayback? target]) async {
    final saved = target ?? pendingSavedPlayback;
    if (saved == null) return;
    _pendingSavedPlaybacks.clear();
    final restored = await _loadSavedPlayback(saved, play: true);
    _showPlaybackMessage(
      restored
          ? 'Continuing saved playback.'
          : 'Could not resume the saved queue.',
    );
    notifyListeners();
  }

  /// Loads a saved queue at its saved track and position. Songs that cannot
  /// load now are skipped; the full saved queue stays in Saved queues.
  Future<bool> _loadSavedPlayback(
    SavedPlayback saved, {
    required bool play,
  }) async {
    final session = _startSession();
    final suppressHistory = !play;
    if (suppressHistory) _suppressHistory = true;
    try {
      final songs = saved.songs
          .map((song) => Map<String, dynamic>.from(song))
          .toList();
      if (songs.isEmpty) return false;
      final sources = <AudioSource>[];
      final originalIndices = <int>[];
      for (var i = 0; i < songs.length; i++) {
        try {
          final source = await _getAudioSource(songs[i]);
          sources.add(source);
          originalIndices.add(i);
        } catch (e, s) {
          AppLogger.error(
            'playback',
            'Could not load saved song "${songs[i]['title']}"',
            error: e,
            stackTrace: s,
          );
        }
      }
      if (!_isSessionValid(session)) return false;
      if (sources.isEmpty) return false;
      final savedIndex = saved.index.clamp(0, songs.length - 1);
      final startIndex = restoredQueueIndex(originalIndices, savedIndex);
      final exactTrack = originalIndices[startIndex] == savedIndex;
      final positionMs = exactTrack ? saved.positionMs : 0;
      final startSong = songs[originalIndices[startIndex]];
      _warmSong(Map<String, dynamic>.from(startSong));
      await _player.setAudioSources(
        sources,
        initialIndex: startIndex,
        initialPosition: Duration(milliseconds: positionMs),
      );
      if (!_isSessionValid(session)) return false;
      if (play) await _player.play();
      _savePlaybackState(force: true, positionMs: positionMs);
      return true;
    } catch (e, s) {
      AppLogger.error(
        'playback',
        'Could not restore saved playback',
        error: e,
        stackTrace: s,
      );
      return false;
    } finally {
      if (suppressHistory) {
        // Let the initial queue and track events finish before history is on.
        await Future<void>.delayed(Duration.zero);
        _suppressHistory = false;
      }
    }
  }

  void _showPlaybackMessage(String text) {
    appMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 4)),
    );
  }

  List<Map<String, dynamic>>? _queueSongs() {
    final songs = <Map<String, dynamic>>[];
    for (final source in _songList) {
      final tag = source.tag;
      if (tag is! MediaItem || tag.extras == null) return null;
      songs.add(Map<String, dynamic>.from(tag.extras!));
    }
    return songs;
  }

  Future<RecoveryAction?> _askRecoveryAction(String title) async {
    final context = appNavigatorKey.currentContext;
    if (context == null) return RecoveryAction.stop;
    return showDialog<RecoveryAction>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text('Could not play "$title"'),
        content: const Text('Retry the track, or stop playback.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, RecoveryAction.stop),
            child: const Text('Stop'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, RecoveryAction.retry),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Future<void> _recoverPlayback({
    List<Map<String, dynamic>>? songs,
    int? index,
  }) async {
    if (_recovering) return;
    _recovering = true;
    try {
      final queue = songs ?? _queueSongs();
      final trackIndex = index ?? _currentIndex.value;
      if (queue == null || queue.isEmpty || trackIndex == null) return;
      if (trackIndex < 0 || trackIndex >= queue.length) return;
      final title = queue[trackIndex]['title']?.toString() ?? 'this track';
      if (await NetworkStatus.isOffline()) {
        _pendingQueueRetry = _PendingQueueRetry(
          songs: queue,
          index: trackIndex,
        );
        try {
          await _player.pause();
        } catch (_) {}
        _showPlaybackMessage(
          'You are offline. Playback will resume when the network returns.',
        );
        return;
      }
      final session = _startSession();
      var deferredOffline = false;
      try {
        await PlaybackRecovery.run(
          isActive: () => _isSessionValid(session),
          reload: () async {
            final sources = await _getAudioSources(queue);
            if (!_isSessionValid(session)) return;
            // Reload the whole queue at the same index.
            await PlaybackRecovery.reloadOnce(
              load: () async {
                await _player.setAudioSources(
                  sources,
                  initialIndex: trackIndex,
                );
                if (!_isSessionValid(session)) return;
                await _player.play();
              },
              // just_audio reports playback failures on errorStream. They do
              // not come as errors on playbackEventStream.
              errors: _player.errorStream,
              isActive: () => _isSessionValid(session),
            );
          },
          askAction: () async {
            if (await NetworkStatus.isOffline()) {
              deferredOffline = true;
              _pendingQueueRetry = _PendingQueueRetry(
                songs: queue,
                index: trackIndex,
              );
              return RecoveryAction.stop;
            }
            return _askRecoveryAction(title);
          },
          onRetryFailed: (error, stackTrace, attempt) {
            AppLogger.error(
              'playback',
              'Retry $attempt failed for $title',
              error: error,
              stackTrace: stackTrace,
            );
          },
          onStopped: () {
            if (!deferredOffline) {
              _showPlaybackMessage('Playback stopped. Check your connection.');
            }
          },
          pause: () => _player.pause(),
        );
      } finally {
        if (deferredOffline) {
          _showPlaybackMessage(
            'You are offline. Playback will resume when the network returns.',
          );
        }
      }
    } finally {
      _recovering = false;
      if (_pendingQueueRetry != null) {
        unawaited(_retryDeferredAfterRecovery());
      }
    }
  }

  Future<void> _retryDeferredAfterRecovery() async {
    await Future<void>.delayed(Duration.zero);
    if (_recovering || _pendingQueueRetry == null) return;
    if (await NetworkStatus.isOffline()) return;
    await _retryAfterReconnect();
  }

  Future<void> _loadLoudnessEnhancer() async {
    await _loudnessEnhancer.setEnabled(
      GetIt.I<SettingsManager>().loudnessEnabled,
    );

    await _loudnessEnhancer.setTargetGain(
      GetIt.I<SettingsManager>().loudnessTargetGain,
    );
  }

  Future<Map> getEqualizerParameters() async {
    Map storedParams = GetIt.I<SettingsManager>().equalizerParameters;
    if (storedParams.isNotEmpty) return storedParams;
    _equalizerParams = await _equalizer!.parameters;
    await GetIt.I<SettingsManager>().setEqualizerParameters(
      _equalizerParams!.toMap(),
    );
    return GetIt.I<SettingsManager>().equalizerParameters;
  }

  Future<void> _loadEqualizer() async {
    if (!Platform.isAndroid || _equalizer == null) return;
    await _equalizer!.setEnabled(GetIt.I<SettingsManager>().equalizerEnabled);
    _equalizer!.parameters.then((value) async {
      _equalizerParams ??= value;
      if (GetIt.I<SettingsManager>().equalizerParameters.isEmpty) {
        GetIt.I<SettingsManager>().setEqualizerParameters(
          _equalizerParams!.toMap(),
        );
      } else {
        List<double> storedBandsGain =
            GetIt.I<SettingsManager>().equalizerBandsGain;
        final List<AndroidEqualizerBand> bands = _equalizerParams!.bands;
        for (var e in bands) {
          final gain = storedBandsGain.isNotEmpty
              ? storedBandsGain[e.index]
              : 0.0;
          _equalizerParams!.bands[e.index].setGain(gain);
        }
      }
    });
  }

  Future<void> setLoudnessEnabled(bool value) async {
    await _loudnessEnhancer.setEnabled(value);
    GetIt.I<SettingsManager>().loudnessEnabled = value;
  }

  Future<void> setEqualizerEnabled(bool value) async {
    await _equalizer?.setEnabled(value);
    GetIt.I<SettingsManager>().equalizerEnabled = value;
  }

  Future<void> setLoudnessTargetGain(double value) async {
    await _loudnessEnhancer.setTargetGain(value);
    GetIt.I<SettingsManager>().loudnessTargetGain = value;
  }

  Future<void> setEqualizerBandGain(int bandIndex, double gain) async {
    await GetIt.I<SettingsManager>().setEqualizerBandsGain(bandIndex, gain);
    _equalizerParams = await _equalizer!.parameters;
    await _equalizerParams!.bands[bandIndex].setGain(gain);
  }

  void _listenToChangesInPlaylist() {
    _listen(_player.sequenceStream, (playlist) {
      final List<IndexedAudioSource> newList = (playlist)
          .cast<IndexedAudioSource>();

      if (listEquals(newList, _songList)) return;

      final bool shouldAdd = (_songList.isEmpty && newList.isNotEmpty);

      if (newList.isEmpty) {
        _currentSongNotifier.value = null;
        _currentIndex.value = null;
        _songList = [];
      } else {
        _songList = newList;

        final playerIndex = _player.currentIndex;
        final currentIndex =
            (playerIndex != null &&
                playerIndex >= 0 &&
                playerIndex < _songList.length)
            ? playerIndex
            : (_currentIndex.value ?? 0).clamp(0, _songList.length - 1).toInt();
        _currentIndex.value = currentIndex;
        _latePrefetchVideoId = null;
        _currentSongNotifier.value = (_songList.length > currentIndex)
            ? _songList[currentIndex].tag
            : null;
      }

      if (shouldAdd == true &&
          _currentSongNotifier.value != null &&
          shouldAddPlaybackHistory(
            songSourceOf(_currentSongNotifier.value!.extras),
            restoringSavedQueue: _suppressHistory,
          )) {
        addHistory(_currentSongNotifier.value!.extras!);
      }

      _prefetchAroundCurrent();
      notifyListeners();
    });
  }

  void _listenToPlaybackState() {
    _listen(_player.playerStateStream, (event) {
      final isPlaying = event.playing;
      final processingState = event.processingState;
      if (processingState == ProcessingState.loading ||
          processingState == ProcessingState.buffering) {
        _buttonState.value = ButtonState.loading;
      } else if (!isPlaying || processingState == ProcessingState.idle) {
        _buttonState.value = ButtonState.paused;
      } else if (processingState != ProcessingState.completed) {
        _buttonState.value = ButtonState.playing;
      } else {
        if (_playbackEndedEarly()) {
          final progress = _progressBarState.value;
          AppLogger.error(
            'playback',
            'Playback ended early',
            error:
                'position ${progress.current.inSeconds}s of ${progress.total.inSeconds}s',
          );
          unawaited(_recoverPlayback());
        } else {
          _player.seek(Duration.zero);
          _player.pause();
        }
      }
      if (!isPlaying) _savePlaybackState(force: true);
    });
    // just_audio reports playback failures on errorStream. They do not come
    // as errors on playbackEventStream.
    _listen(
      _player.errorStream,
      (error) {
        AppLogger.error('playback', 'Playback error', error: error);
        _recoverPlayback();
      },
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.error(
          'playback',
          'Playback error stream failed',
          error: error,
          stackTrace: stackTrace,
        );
      },
    );
  }

  /// A stream cut by a network failure can end with `completed` long before
  /// the track is over. Treat that as a playback failure, not a normal end.
  bool _playbackEndedEarly() {
    final progress = _progressBarState.value;
    return playbackEndedEarly(progress.current, progress.total);
  }

  void _listenToCurrentPosition() {
    _listen(_player.positionStream, (position) {
      final oldState = _progressBarState.value;
      if (oldState.current != position) {
        _progressBarState.value = ProgressBarState(
          current: position,
          buffered: oldState.buffered,
          total: oldState.total,
        );
      }
      _scrobble.maybeScrobble(
        position,
        playing: _player.playing,
        totalDuration: _player.duration,
      );
      _prefetchNextNearEnd(position);
      _handleCrossfade(position);
      _savePlaybackState();
    });
  }

  void _listenToBufferedPosition() {
    _listen(_player.bufferedPositionStream, (position) {
      final oldState = _progressBarState.value;
      if (oldState.buffered != position) {
        _progressBarState.value = ProgressBarState(
          current: oldState.current,
          buffered: position,
          total: oldState.total,
        );
      }
    });
  }

  void _listenToTotalDuration() {
    _listen(_player.durationStream, (position) {
      final oldState = _progressBarState.value;
      if (oldState.total != position) {
        _progressBarState.value = ProgressBarState(
          current: oldState.current,
          buffered: oldState.buffered,
          total: position ?? Duration.zero,
        );
      }
      _scrobble.updateDuration(position);
    });
  }

  void _listenToShuffle() {
    _listen(_player.shuffleModeEnabledStream, (data) {
      _shuffleModeEnabled = data;
      notifyListeners();
    });
  }

  void _listenToChangesInSong() {
    _listen(_player.currentIndexStream, (index) {
      if (_songList.isNotEmpty && _currentIndex.value != index) {
        final fadeBase = _fadeOutBaseVolume;
        _fadeOutBaseVolume = null;
        if (fadeBase != null && _crossfadeDuration > Duration.zero) {
          _startFadeIn(fadeBase);
        }
        _currentIndex.value = index;
        _currentSongNotifier.value =
            index != null && _songList.isNotEmpty && index < _songList.length
            ? _songList[index].tag
            : null;
        if (_songList.isNotEmpty && _currentIndex.value != null) {
          final MediaItem item = _songList[_currentIndex.value!].tag;
          if (shouldAddPlaybackHistory(
            songSourceOf(item.extras),
            restoringSavedQueue: _suppressHistory,
          )) {
            addHistory(item.extras!);
          }
          _scrobble.start(item);
        }
        _latePrefetchVideoId = null;
        _savePlaybackState(force: true, positionMs: 0);
        _prefetchAroundCurrent();
        notifyListeners();
      }
    });
  }

  bool _isYouTubeSong(Map<String, dynamic> song) =>
      songSourceOf(song) == SongSource.youtube;

  bool _isDownloadedSong(Map<String, dynamic> song) {
    final download = GetIt.I<DownloadManager>().getDownload(song['videoId']);
    return download != null &&
        download['status'] == 'DOWNLOADED' &&
        download['path'] != null;
  }

  /// Resolves the YouTube audio address now, and optionally saves the first
  /// bytes, so playback does not wait for this lookup later.
  void _warmSong(Map<String, dynamic>? song, {bool preload = false}) {
    if (song == null || !_isYouTubeSong(song) || _isDownloadedSong(song)) {
      return;
    }
    final videoId = song['videoId']?.toString() ?? '';
    if (videoId.isEmpty) return;
    final quality = GetIt.I<SettingsManager>().streamingQuality.name
        .toLowerCase();
    if (preload) {
      unawaited(prefetchAudioStream(videoId, quality: quality));
    } else {
      unawaited(() async {
        try {
          await resolveAudioStream(videoId, quality: quality);
        } catch (_) {
          // The normal playback path will try again.
        }
      }());
    }
  }

  /// Resolves the YouTube audio address for [song] now, so playback can
  /// start faster when the user taps it.
  void warmSongForPlayback(Map<String, dynamic>? song) {
    _warmSong(song);
  }

  /// Warms the current YouTube song and preloads the next song in the queue.
  void _prefetchAroundCurrent() {
    final index = _currentIndex.value;
    if (index == null) return;
    final songs = _queueSongs();
    if (songs == null || index < 0 || index >= songs.length) return;
    _warmSong(songs[index]);
    _prefetchNextInQueue();
  }

  /// Preloads the first bytes of the queue item after the current song, so it
  /// can start quickly when the current song ends.
  void _prefetchNextInQueue({bool retry = false}) {
    final index = _currentIndex.value;
    if (index == null) return;
    final songs = _queueSongs();
    if (songs == null || index < 0 || index + 1 >= songs.length) return;
    final next = songs[index + 1];
    if (!_isYouTubeSong(next) || _isDownloadedSong(next)) return;
    final videoId = next['videoId']?.toString() ?? '';
    if (videoId.isEmpty) return;
    if (!retry && _prefetchedNextVideoId == videoId) return;
    _prefetchedNextVideoId = videoId;
    _warmSong(next, preload: true);
  }

  /// If the prefetch at the start of the track did not work, try again near
  /// the end of the current song. Each track gets one late retry.
  void _prefetchNextNearEnd(Duration position) {
    final total = _progressBarState.value.total;
    if (total <= Duration.zero || position <= Duration.zero) return;
    final remaining = total - position;
    if (remaining <= Duration.zero || remaining > const Duration(seconds: 20)) {
      return;
    }
    final index = _currentIndex.value;
    if (index == null) return;
    final songs = _queueSongs();
    if (songs == null || index < 0 || index + 1 >= songs.length) return;
    final next = songs[index + 1];
    if (!_isYouTubeSong(next) || _isDownloadedSong(next)) return;
    final videoId = next['videoId']?.toString() ?? '';
    if (videoId.isEmpty || _latePrefetchVideoId == videoId) return;
    _latePrefetchVideoId = videoId;
    _prefetchNextInQueue(retry: true);
  }

  Future<List> _fetchAndQueueSongs({
    String? videoId,
    String? playlistId,
    String continuation = '',
    String? params,
    bool radio = false,
    bool shuffle = false,
    bool isNext = false,
    int offset = 0,
    int maxContinuations = 50, // playlist and albums with up to 24 * 51 songs
    Object? session,
  }) async {
    Map songs = await GetIt.I<YTMusic>().getNextSongList(
      videoId: videoId,
      playlistId: playlistId,
      continuation: continuation,
      params: params,
      radio: radio,
      shuffle: shuffle,
    );
    if (!_isSessionValid(session)) return [];
    if (songs["continuation"] != null && maxContinuations > 0) {
      final newOffset = offset + songs["contents"].length as int;
      _fetchAndQueueSongs(
        continuation: songs["continuation"],
        isNext: isNext,
        offset: newOffset,
        maxContinuations: maxContinuations - 1,
        session: session,
      ).then((s) async {
        if (!_isSessionValid(session)) return;
        await _addSongListToQueue(s, isNext: isNext, offset: newOffset);
      });
    }
    return songs["contents"];
  }

  void changeLoopMode() {
    switch (_loopMode.value) {
      case LoopMode.off:
        _loopMode.value = LoopMode.all;
        break;
      case LoopMode.all:
        _loopMode.value = LoopMode.one;
        break;
      default:
        _loopMode.value = LoopMode.off;
        break;
    }
    _player.setLoopMode(_loopMode.value);
  }

  Future<void> skipSilence(bool value) async {
    await _player.setSkipSilenceEnabled(value);
    GetIt.I<SettingsManager>().skipSilence = value;
  }

  Future<AudioSource> _getAudioSource(Map<String, dynamic> song) async {
    final source = songSourceOf(song);
    if (source == SongSource.radio) {
      final streamUrl = song['streamUrl']?.toString() ?? '';
      if (streamUrl.isEmpty) {
        throw Exception('Radio station has no stream URL.');
      }
      if (await NetworkStatus.isOffline()) {
        throw const OfflinePlaybackException();
      }
      final tag = MediaItem(
        id: song['videoId'] ?? 'radio',
        title: song['title'] ?? 'Radio',
        artist: song['subtitle'],
        extras: song,
      );
      return AudioSource.uri(Uri.parse(streamUrl), tag: tag);
    }
    if (source == SongSource.local) {
      final filePath = song['filePath']?.toString() ?? '';
      if (filePath.isEmpty || !await File(filePath).exists()) {
        throw Exception('Local file not found.');
      }
      final artPath = song['localArtPath']?.toString() ?? '';
      final tag = MediaItem(
        id: song['videoId'] ?? filePath,
        title: song['title'] ?? 'Unknown title',
        artist: song['artist']?.toString(),
        album: song['albumName']?.toString(),
        artUri: artPath.isNotEmpty ? Uri.file(artPath) : null,
        extras: song,
      );
      return AudioSource.file(filePath, tag: tag);
    }
    if (source == SongSource.remote) {
      final streamUrl = song['streamUrl']?.toString() ?? '';
      if (streamUrl.isEmpty) {
        throw Exception('Server track has no stream URL.');
      }
      if (await NetworkStatus.isOffline()) {
        throw const OfflinePlaybackException();
      }
      final thumbnails = song['thumbnails'];
      final artUrl =
          thumbnails is List &&
              thumbnails.isNotEmpty &&
              thumbnails.first is Map &&
              thumbnails.first['url'] != null
          ? thumbnails.first['url'].toString()
          : '';
      final tag = MediaItem(
        id: song['videoId'] ?? 'remote',
        title: song['title'] ?? 'Unknown title',
        artist: song['artist']?.toString(),
        album: song['albumName']?.toString(),
        artUri: artUrl.isNotEmpty ? Uri.parse(artUrl) : null,
        extras: song,
      );
      return AudioSource.uri(Uri.parse(streamUrl), tag: tag);
    }
    final thumbnails = song['thumbnails'];
    String? artUrl;
    if (thumbnails is List && thumbnails.isNotEmpty) {
      final first = thumbnails.first;
      if (first is Map && first['url'] != null) {
        artUrl = first['url'].toString().replaceAll('w60-h60', 'w225-h225');
      }
    }
    final artists = song['artists'];
    MediaItem tag = MediaItem(
      id: song['videoId'],
      title: song['title'] ?? 'Title',
      album: song['album']?['name'],
      artUri: artUrl != null ? Uri.tryParse(artUrl) : null,
      artist: artists is List
          ? artists
                .map((artist) => artist is Map ? artist['name'] : artist)
                .where((name) => name != null)
                .join(',')
          : null,
      extras: song,
    );

    final downloadSong = GetIt.I<DownloadManager>().getDownload(
      song['videoId'],
    );
    final downloadedPath = downloadSong?['path']?.toString();
    final bool isDownloaded =
        downloadSong != null &&
        downloadSong['status'] == 'DOWNLOADED' &&
        downloadedPath != null &&
        (await File(downloadedPath).exists());
    final playDownloadsFirst = GetIt.I<SettingsManager>().playDownloadsFirst;
    if (isDownloaded && playDownloadsFirst) {
      return AudioSource.file(downloadedPath, tag: tag);
    }
    final offline = await NetworkStatus.isOffline();
    if (shouldUseDownloadedCopy(
      isDownloaded: isDownloaded,
      playDownloadsFirst: false,
      offline: offline,
    )) {
      return AudioSource.file(downloadedPath!, tag: tag);
    }
    if (offline) {
      throw const OfflinePlaybackException();
    }
    final quality = GetIt.I<SettingsManager>().streamingQuality.name
        .toLowerCase();
    final serverUrl = audioStreamServerUrl;
    if (serverUrl != null) {
      return AudioSource.uri(
        Uri.parse(
          '$serverUrl?id=${Uri.encodeQueryComponent(song['videoId'])}'
          '&quality=$quality',
        ),
        tag: tag,
      );
    }
    return YouTubeAudioSource(
      videoId: song['videoId'],
      quality: quality,
      tag: tag,
    );
  }

  Future<List<AudioSource>> _getAudioSources(List songs) async {
    return await Future.wait(
      songs.map((song) async {
        final mapSong = Map<String, dynamic>.from(song);
        return await _getAudioSource(mapSong);
      }),
    );
  }

  Future<List> _getPlaylistSongs({
    required Map<String, dynamic> mediaItem,
    required Object? session,
    bool isNext = false,
  }) async {
    if (mediaItem['songs'] != null) {
      // Get Custom or Downloaded Playlist songs
      return mediaItem['songs'];
    } else {
      // Get Online Playlist songs
      return await _fetchAndQueueSongs(
        playlistId: mediaItem['playlistId'],
        isNext: isNext,
        maxContinuations: mediaItem['type'] == 'ARTIST' ? 0 : 50,
        session: session,
      );
    }
  }

  Future<void> playSong(Map<String, dynamic> song) async {
    if (song['videoId'] == null) return;
    final session = _startSession();

    // clear sources and set the tapped song as the single source so it plays immediately
    try {
      _warmSong(Map<String, dynamic>.from(song));
      await _player.clearAudioSources();
      final source = await _getAudioSource(song);
      if (!_isSessionValid(session)) return;
      await _player.setAudioSources([source]);
      await _player.play();
    } on OfflinePlaybackException {
      AppLogger.error(
        'playback',
        'Offline: could not start "${song['title']}"',
      );
      if (!_isSessionValid(session)) return;
      _rememberPendingSong(song, session);
      _showPlaybackMessage(offlineSongMessage);
    } catch (e, s) {
      AppLogger.error(
        'playback',
        'Could not start "${song['title']}"',
        error: e,
        stackTrace: s,
      );
      if (!_isSessionValid(session)) return;
      if (await NetworkStatus.isOffline()) {
        _rememberPendingSong(song, session);
        _showPlaybackMessage(offlineSongMessage);
        return;
      }
      await _retrySong(song, session);
    }
  }

  Future<void> _retrySong(Map<String, dynamic> song, Object session) async {
    for (var attempt = 1; attempt <= 2; attempt++) {
      await Future.delayed(Duration(seconds: attempt));
      if (!_isSessionValid(session)) return;
      if (await NetworkStatus.isOffline()) {
        _rememberPendingSong(song, session);
        _showPlaybackMessage(offlineSongMessage);
        return;
      }
      try {
        final source = await _getAudioSource(Map<String, dynamic>.from(song));
        if (!_isSessionValid(session)) return;
        await _player.setAudioSources([source]);
        if (!_isSessionValid(session)) return;
        await _player.play();
        return;
      } catch (e, s) {
        AppLogger.error(
          'playback',
          'Retry $attempt failed for "${song['title']}"',
          error: e,
          stackTrace: s,
        );
      }
    }
    if (!_isSessionValid(session)) return;
    _rememberPendingSong(song, session);
    if (await NetworkStatus.isOffline()) {
      _showPlaybackMessage(offlineSongMessage);
      return;
    }
    _showPlaybackMessage(
      'Could not play "${song['title'] ?? 'this track'}". Check your connection.',
    );
  }

  Future<void> playNext(Map<String, dynamic> mediaItem) async {
    final session = _startSession();
    // Case 1: A single video/song
    if (mediaItem['videoId'] != null) {
      final AudioSource audioSource;
      try {
        audioSource = await _getAudioSource(mediaItem);
      } on OfflinePlaybackException {
        _showPlaybackMessage(offlineSongMessage);
        return;
      }

      // Determine insertion position
      final currentIndex = _player.currentIndex ?? -1;
      final sequenceLength = _player.sequence.length;
      final insertIndex = (currentIndex + 1).clamp(0, sequenceLength);

      if (!_isSessionValid(session)) return;
      // If player already has something in the queue
      if (sequenceLength > 0) {
        await _player.insertAudioSource(insertIndex, audioSource);
      } else {
        // If queue is empty, just set audio source
        await _player.setAudioSource(audioSource);
      }
    } else {
      // Case 2: Playlist
      List songs = await _getPlaylistSongs(
        mediaItem: mediaItem,
        session: _activeSession,
        isNext: true,
      );
      if (!_isSessionValid(session)) return;
      await _addSongListToQueue(songs, isNext: true);
    }
  }

  Future<void> playAll(List songs, {int index = 0, String? queueId}) async {
    final session = _startSession();
    try {
      await _player.clearAudioSources();

      // Build the source list. Offline, skip songs that need the network.
      final List<AudioSource> sources = [];
      final List<int> sourceOrder = [];
      if (await NetworkStatus.isOffline()) {
        for (var i = 0; i < songs.length; i++) {
          try {
            final source = await _getAudioSource(
              Map<String, dynamic>.from(songs[i]),
            );
            sources.add(source);
            sourceOrder.add(i);
          } on OfflinePlaybackException {
            // Not downloaded and needs the network. Skip this song.
          }
        }
        if (!_isSessionValid(session)) return;
        if (sources.isEmpty) {
          _showPlaybackMessage(offlineQueueMessage);
          return;
        }
      } else {
        final onlineSources = await _getAudioSources(songs);
        if (!_isSessionValid(session)) return;
        if (onlineSources.isEmpty) return;
        sources.addAll(onlineSources);
      }

      final startOriginal = songs.isEmpty
          ? 0
          : index.clamp(0, songs.length - 1);
      final int startIndex;
      if (sourceOrder.isEmpty) {
        startIndex = startOriginal.clamp(0, sources.length - 1);
      } else {
        final found = sourceOrder.indexOf(startOriginal);
        startIndex = found >= 0 ? found : 0;
      }
      if (sourceOrder.isNotEmpty && sources.length < songs.length) {
        _showPlaybackMessage('Offline: playing downloaded songs only.');
      }
      _warmSong(Map<String, dynamic>.from(songs[startOriginal]));
      try {
        await _player.setAudioSources(sources, initialIndex: startIndex);
        if (!_isSessionValid(session)) return;
        await _player.seek(Duration.zero, index: startIndex);
        if (!_player.playing) await _player.play();
        if (_isSessionValid(session)) _activeQueueId.value = queueId;
      } catch (e, s) {
        AppLogger.error(
          'playback',
          'Could not start queue item $startIndex',
          error: e,
          stackTrace: s,
        );
        if (!_isSessionValid(session)) return;
        _showPlaybackMessage('Playback failed. Could not start this queue.');
        unawaited(_recoverPlayback());
      }
    } catch (e, s) {
      if (!_isSessionValid(session)) return;
      AppLogger.error(
        'playback',
        'Could not build the playback queue',
        error: e,
        stackTrace: s,
      );
      _showPlaybackMessage(
        await NetworkStatus.isOffline()
            ? offlineQueueMessage
            : 'Could not load this queue. Check your connection.',
      );
    }
  }

  Future<void> addToQueue(Map<String, dynamic> mediaItem) async {
    final session = _startSession();
    // Case 1: A single video/song
    if (mediaItem['videoId'] != null) {
      final audioSource = await _getAudioSource(mediaItem);
      if (!_isSessionValid(session)) return;
      if (_player.sequence.isEmpty) {
        // If queue is empty, just set audio source
        await _player.setAudioSource(audioSource);
      } else {
        // If player already has something in the queue
        await _player.addAudioSource(audioSource);
      }
      // Case 2: Playlist
    } else {
      List songs = await _getPlaylistSongs(
        mediaItem: mediaItem,
        session: _activeSession,
      );
      if (!_isSessionValid(session)) return;
      await _addSongListToQueue(songs, isNext: false);
    }
  }

  Future<void> startRelated(
    Map<String, dynamic> song, {
    bool radio = false,
    bool shuffle = false,
    bool isArtist = false,
  }) async {
    final session = _startSession();
    try {
      await _player.clearAudioSources();
      if (!isArtist) {
        final source = await _getAudioSource(song);
        if (!_isSessionValid(session)) return;
        await _player.setAudioSource(source);
      }
      List songs = await _fetchAndQueueSongs(
        videoId: song['videoId'],
        playlistId: song['playlistRadioId'],
        radio: radio,
        shuffle: shuffle,
        maxContinuations: 0,
        session: session,
      );
      if (!_isSessionValid(session)) return;
      if (songs.isNotEmpty) songs.removeAt(0);
      await _addSongListToQueue(songs);
      if (!_isSessionValid(session)) return;
      await _player.play();
    } catch (e, s) {
      if (!_isSessionValid(session)) return;
      AppLogger.error(
        'playback',
        'Could not start related playback',
        error: e,
        stackTrace: s,
      );
      _showPlaybackMessage('Could not start the radio. Check your connection.');
    }
  }

  Future<void> startPlaylistSongs(Map endpoint, {bool shuffle = false}) async {
    final session = _startSession();
    try {
      await _player.clearAudioSources();
      List songs = await _fetchAndQueueSongs(
        playlistId: endpoint['playlistId'],
        params: endpoint['params'],
        maxContinuations: endpoint['type'] == 'ARTIST' ? 0 : 50,
        session: session,
      );
      if (!_isSessionValid(session)) return;
      if (shuffle && songs.length > 1) {
        songs = List.of(songs)..shuffle();
      }
      await _addSongListToQueue(songs);
      if (!_isSessionValid(session)) return;
      await _player.play();
    } catch (e, s) {
      if (!_isSessionValid(session)) return;
      AppLogger.error(
        'playback',
        'Could not start playlist playback',
        error: e,
        stackTrace: s,
      );
      _showPlaybackMessage(
        'Could not start this playlist. Check your connection.',
      );
    }
  }

  Future<void> stop() async {
    _clearPendingRetries();
    _activeSession = null;
    _activeQueueId.value = null;
    _cancelCrossfade();
    // Keep saved queues so they can still be resumed after a restart.
    await _player.stop();
    await _player.clearAudioSources();
    await _player.seek(Duration.zero, index: 0);
    _currentIndex.value = null;
    _currentSongNotifier.value = null;
    _prefetchedNextVideoId = null;
    _latePrefetchVideoId = null;
    notifyListeners();
  }

  Future<void> _addSongListToQueue(
    List songs, {
    bool isNext = false,
    int offset = 0,
  }) async {
    if (songs.isEmpty) return;

    // Convert your song objects into AudioSources
    final newSources = await _getAudioSources(songs);

    // Current queue length
    final queueLength = _player.sequence.length;
    if (queueLength > 0) {
      if (isNext) {
        // Insert immediately after the current index
        final currentIndex = _player.currentIndex ?? -1;
        int insertIndex = (currentIndex + offset + 1).clamp(0, queueLength);
        await _player.insertAudioSources(insertIndex, newSources);
      } else {
        // Append to the end
        await _player.addAudioSources(newSources);
      }
    } else {
      // If queue is empty, just set audio sources
      await _player.setAudioSources(newSources);
    }
  }

  void _listenToAutofetch() {
    _listen(player.playerStateStream, (state) async {
      if (state.processingState == ProcessingState.completed &&
          _songList.isNotEmpty &&
          !_recovering &&
          !_playbackEndedEarly() &&
          songSourceOf(currentSongNotifier.value?.extras).supportsAutofetch &&
          GetIt.I<SettingsManager>().autofetchSongs) {
        final session = _startSession();
        try {
          List songs = await _fetchAndQueueSongs(
            videoId: _songList[_currentIndex.value ?? 0].tag.id,
            maxContinuations: 0,
            session: session,
          );
          if (!_isSessionValid(session)) return;
          if (songs.isNotEmpty) songs.removeAt(0);
          await _player.clearAudioSources();
          await _addSongListToQueue(songs);
          await _player.play();
        } catch (e, s) {
          AppLogger.error(
            'playback',
            'Could not autofetch more songs',
            error: e,
            stackTrace: s,
          );
        }
      }
    });
  }

  Future<void> setPlaybackSpeed(double speed) async {
    final value = speed.clamp(0.25, 2.0).toDouble();
    try {
      await _player.setSpeed(value);
    } catch (e) {
      AppLogger.error('playback', 'Could not set playback speed', error: e);
    }
  }

  void setTimer(Duration duration) => _sleepTimer.start(duration);

  void cancelTimer() => _sleepTimer.cancel();

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _statsTimer?.cancel();
    _statsTimer = null;
    _fadeInTimer?.cancel();
    _fadeInTimer = null;
    _sleepTimer.cancel();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    unawaited(_player.dispose());
    super.dispose();
  }
}

class _PendingQueueRetry {
  final List<Map<String, dynamic>> songs;
  final int index;

  const _PendingQueueRetry({required this.songs, required this.index});
}

enum ButtonState { loading, paused, playing }

enum LoopState { off, all, one }

class ProgressBarState {
  Duration current;
  Duration buffered;
  Duration total;
  ProgressBarState({
    this.current = Duration.zero,
    this.buffered = Duration.zero,
    this.total = Duration.zero,
  });
}

extension on AndroidEqualizerParameters {
  Map<String, dynamic> toMap() {
    return {
      'maxDecibels': maxDecibels,
      'minDecibels': minDecibels,
      'bands': bands
          .map(
            (e) => {
              'centerFrequency': e.centerFrequency,
              'gain': e.gain,
              'index': e.index,
            },
          )
          .toList(),
    };
  }
}
