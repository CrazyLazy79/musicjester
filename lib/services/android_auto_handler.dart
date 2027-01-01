import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/android_auto_browse.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/favourites_manager.dart';
import 'package:gyawun/services/library.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/network_status.dart';
import 'package:gyawun/services/playlist_import_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:yt_music/ytmusic.dart';

/// Audio handler for Android. It sends the playback state to the media
/// notification and gives Android Auto a browse tree for the library.
class MusicJesterAudioHandler extends BaseAudioHandler
    with SeekHandler, QueueHandler {
  final AndroidAutoBrowse _browse = AndroidAutoBrowse();
  AudioPlayer? _player;
  MediaItem? _lastItem;

  /// Connects the handler to the app's player. Call this after the player
  /// and the library services are registered.
  void attach(MediaPlayer mediaPlayer) {
    final player = mediaPlayer.player;
    _player = player;
    _broadcastState(player.playbackEvent);
    player.playbackEventStream.listen(_broadcastState);
    player.sequenceStateStream.listen((state) {
      final items = <MediaItem>[];
      for (final source in state.sequence) {
        final tag = source.tag;
        if (tag is MediaItem) items.add(tag);
      }
      queue.add(items);
    });
    player.currentIndexStream.listen((_) => _updateMediaItem());
    mediaPlayer.currentSongNotifier.addListener(() {
      final item = mediaPlayer.currentSongNotifier.value;
      mediaItem.add(item);
      if (item != null) _lastItem = item;
    });
  }

  void _updateMediaItem() {
    final player = _player;
    if (player == null) return;
    final sequence = player.sequence;
    final index = player.currentIndex;
    if (index == null || index < 0 || index >= sequence.length) return;
    final tag = sequence[index].tag;
    if (tag is MediaItem) {
      mediaItem.add(tag);
      _lastItem = tag;
    }
  }

  void _broadcastState(PlaybackEvent event) {
    final player = _player;
    if (player == null) return;
    final playing = player.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.stop,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 3],
        processingState: const {
          ProcessingState.idle: AudioProcessingState.idle,
          ProcessingState.loading: AudioProcessingState.loading,
          ProcessingState.buffering: AudioProcessingState.buffering,
          ProcessingState.ready: AudioProcessingState.ready,
          ProcessingState.completed: AudioProcessingState.completed,
        }[player.processingState]!,
        playing: playing,
        updatePosition: player.position,
        bufferedPosition: player.bufferedPosition,
        speed: player.speed,
        queueIndex: event.currentIndex,
      ),
    );
  }

  @override
  Future<void> play() async {
    final player = _player;
    if (player != null && player.sequence.isNotEmpty) await player.play();
  }

  @override
  Future<void> pause() async => _player?.pause();

  @override
  Future<void> seek(Duration position) async => _player?.seek(position);

  @override
  Future<void> stop() async {
    if (GetIt.I.isRegistered<MediaPlayer>()) {
      await GetIt.I<MediaPlayer>().stop();
    } else {
      await _player?.stop();
    }
    await super.stop();
  }

  @override
  Future<void> skipToNext() async {
    final player = _player;
    if (player != null && player.hasNext) await player.seekToNext();
  }

  @override
  Future<void> skipToPrevious() async {
    final player = _player;
    if (player != null && player.hasPrevious) await player.seekToPrevious();
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    final player = _player;
    if (player == null) return;
    if (index < 0 || index >= player.sequence.length) return;
    await player.seek(Duration.zero, index: index);
  }

  @override
  Future<List<MediaItem>> getChildren(
    String parentMediaId, [
    Map<String, dynamic>? options,
  ]) async {
    if (parentMediaId == AudioService.recentRootId) {
      return _lastItem == null ? const [] : [_lastItem!];
    }
    try {
      return _browse.children(
        parentMediaId: parentMediaId,
        rootId: AudioService.browsableRootId,
        favourites: _favourites(),
        downloads: _downloads(),
        playlists: _playlists(),
      );
    } catch (_) {
      return const [];
    }
  }

  List _favourites() {
    if (!GetIt.I.isRegistered<FavouritesManager>()) return const [];
    return GetIt.I<FavouritesManager>().getOrderedSongs();
  }

  List _downloads() {
    if (!GetIt.I.isRegistered<DownloadManager>()) return const [];
    return GetIt.I<DownloadManager>().getDownloadedSongs(null) ?? const [];
  }

  Map<String, Map> _playlists() {
    if (!GetIt.I.isRegistered<LibraryService>()) return const {};
    final playlists = GetIt.I<LibraryService>().userPlaylists;
    final result = <String, Map>{};
    for (final entry in playlists.entries) {
      final value = entry.value;
      if (value is Map) result[entry.key.toString()] = value;
    }
    return result;
  }

  @override
  Future<void> playFromMediaId(
    String mediaId, [
    Map<String, dynamic>? extras,
  ]) async {
    final target = _browse.targetFor(mediaId);
    if (target == null || target.songs.isEmpty) return;
    if (!GetIt.I.isRegistered<MediaPlayer>()) return;
    final index = target.index.clamp(0, target.songs.length - 1);
    await GetIt.I<MediaPlayer>().playAll(target.songs, index: index);
  }

  @override
  Future<void> playFromSearch(
    String query, [
    Map<String, dynamic>? extras,
  ]) async {
    final text = query.trim();
    if (text.isEmpty || !GetIt.I.isRegistered<MediaPlayer>()) return;
    final mediaPlayer = GetIt.I<MediaPlayer>();
    final offlineMatches = _browse.searchSongs(_downloads(), text);
    if (await NetworkStatus.isOffline()) {
      if (offlineMatches.isNotEmpty) {
        await mediaPlayer.playAll(offlineMatches, index: 0);
      }
      return;
    }
    try {
      final ytMusic = GetIt.I<YTMusic>();
      final feed = await ytMusic.search(text, filter: 'songs', limit: 5);
      final song = pickSongFromSearchResult(feed);
      if (song != null && song['videoId'] != null) {
        await mediaPlayer.playSong(Map<String, dynamic>.from(song));
        return;
      }
    } catch (_) {
      // A failed search must not stop the car connection.
    }
    if (offlineMatches.isNotEmpty) {
      await mediaPlayer.playAll(offlineMatches, index: 0);
    }
  }

  @override
  Future<void> onTaskRemoved() async {
    // Swiping the app away closes it: stop the music and the service.
    await stop();
  }
}
