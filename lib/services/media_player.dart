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
import '../utils/url_policy.dart';
import 'app_logger.dart';
import 'bottom_message.dart';
import 'crossfade.dart';
import 'network_status.dart';
import 'playback_recovery.dart';
import 'playback_session_store.dart';
import 'remote_music_service.dart';
import 'playback_state.dart';
import 'scrobble_tracker.dart';
import 'settings_manager.dart';
import 'sleep_timer.dart';

part 'media_player/types.dart';
part 'media_player/state.dart';
part 'media_player/equalizer.dart';
part 'media_player/crossfade.dart';
part 'media_player/recovery.dart';
part 'media_player/saved_queue.dart';
part 'media_player/listeners.dart';
part 'media_player/prefetch.dart';
part 'media_player/sources.dart';
part 'media_player/queue.dart';
part 'media_player/controls.dart';
part 'media_player/playback_song.dart';
part 'media_player/playback_queue.dart';
part 'media_player/playback_related.dart';

class MediaPlayer extends _MediaPlayerBase
    with
        _MediaPlayerEqualizer,
        _MediaPlayerCrossfade,
        _MediaPlayerRecovery,
        _MediaPlayerSavedQueue,
        _MediaPlayerListeners,
        _MediaPlayerPrefetch,
        _MediaPlayerSources,
        _MediaPlayerQueue,
        _MediaPlayerControls,
        _MediaPlayerSongPlayback,
        _MediaPlayerQueuePlayback,
        _MediaPlayerRelatedPlayback {
  MediaPlayer();

  @visibleForTesting
  void debugStartFadeIn(double baseVolume) => _startFadeIn(baseVolume);

  @visibleForTesting
  bool get debugHasFadeInTimer => _fadeInTimer != null;

  @visibleForTesting
  double? get debugFadeInBaseVolume => _fadeInBaseVolume;
}
