part of '../media_player.dart';

abstract class _MediaPlayerBase extends ChangeNotifier {
  late final AudioPlayer _player;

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
  int _playbackGeneration = 0;
  final Map<Object, List<Future<void> Function(int? insertAt)>>
  _pendingContinuations = {};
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
  int _fadeInGeneration = 0;
  Timer? _statsTimer;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _disposed = false;
  Future<void>? _playerDispose;
  late final Future<void> _initialized;

  final _loudnessEnhancer = AndroidLoudnessEnhancer();
  AndroidEqualizer? _equalizer;
  AndroidEqualizerParameters? _equalizerParams;

  _MediaPlayerBase() {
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
    _playbackGeneration++;
    _pendingContinuations.clear();
    _clearPendingRetries();
    _activeQueueId.value = null;
    _cancelCrossfade();
    return _activeSession = Object();
  }

  /// Starts a queue change without replacing the playback session.
  _QueueOperationToken _startQueueOperation() =>
      _QueueOperationToken(_playbackGeneration);

  bool _isQueueOperationValid(_QueueOperationToken operation) =>
      operation.playbackGeneration == _playbackGeneration;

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

  bool _isSessionValid(Object? session) {
    if (session is _QueueOperationToken) {
      return _isQueueOperationValid(session);
    }
    return _activeSession == session;
  }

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
    _playerDispose = _disposeAudioPlayer();
    unawaited(_playerDispose);
    super.dispose();
  }

  Future<void> _disposeAudioPlayer() async {
    try {
      await _player.dispose();
    } catch (e, s) {
      AppLogger.error(
        'playback',
        'Could not close the audio player',
        error: e,
        stackTrace: s,
      );
    }
  }

  /// Stops timers and waits for the audio player to close.
  Future<void> close() async {
    dispose();
    await (_playerDispose ?? Future<void>.value());
  }

  // Implemented by the feature part files.
  Future<void> _loadLoudnessEnhancer();
  Future<void> _loadEqualizer();
  Future<void> _retryAfterReconnect();
  Future<void> _recoverPlayback();
  Future<void> _loadPlaybackState();
  void _savePlaybackState({bool force = false, int? positionMs});
  Duration get _crossfadeDuration;
  void _cancelCrossfade();
  void _handleCrossfade(Duration position);
  void _startFadeIn(double baseVolume);
  void _listenToChangesInPlaylist();
  void _listenToPlaybackState();
  bool _playbackEndedEarly();
  void _listenToCurrentPosition();
  void _listenToBufferedPosition();
  void _listenToTotalDuration();
  void _listenToChangesInSong();
  void _listenToShuffle();
  void _listenToAutofetch();
  void _warmSong(Map<String, dynamic>? song);
  void _prefetchAroundCurrent();
  void _prefetchNextNearEnd(Duration position);
  Future<AudioSource> _getAudioSource(Map<String, dynamic> song);
  Future<List<AudioSource>> _getAudioSources(List songs);
  Future<List> _getPlaylistSongs({
    required Map<String, dynamic> mediaItem,
    required Object? session,
    bool isNext = false,
  });
  Future<List> _fetchAndQueueSongs({
    String? videoId,
    String? playlistId,
    String? params,
    bool radio = false,
    bool shuffle = false,
    bool isNext = false,
    int maxContinuations = 50,
    Object? session,
  });
  Future<void> _addSongListToQueue(
    List songs, {
    bool isNext = false,
    Object? session,
  });
}
