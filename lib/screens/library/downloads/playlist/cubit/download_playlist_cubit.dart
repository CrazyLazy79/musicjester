import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/app_logger.dart';
import 'package:gyawun/services/download_manager.dart';

part 'download_playlist_state.dart';

class DownloadPlaylistCubit extends Cubit<DownloadPlaylistState> {
  final String playlistId;
  final DownloadManager _manager = GetIt.I<DownloadManager>();

  late final VoidCallback _listener;

  DownloadPlaylistCubit(this.playlistId)
    : super(const DownloadPlaylistLoading()) {
    _listener = () {
      if (!isClosed) {
        _emitState();
      }
    };

    _manager.playlistsNotifier.addListener(_listener);
  }

  Future<void> load() async {
    _emitState();
    await _verifyPlaylistIntegrity();
  }

  void _emitState() {
    if (isClosed) return;

    final allPlaylists = _manager.playlistsNotifier.value;
    final playlist = allPlaylists[playlistId];

    if (playlist == null || playlist['songs'] == null) {
      emit(const DownloadPlaylistError('Playlist not available'));
      return;
    }

    emit(
      DownloadPlaylistLoaded(
        playlist: playlist,
        songs: List.from(playlist['songs']),
      ),
    );
  }

  Future<void> _verifyPlaylistIntegrity() async {
    try {
      final allPlaylists = _manager.playlistsNotifier.value;
      final playlist = allPlaylists[playlistId];
      if (playlist == null) return;

      final rawSongs = playlist['songs'];
      if (rawSongs is! List) return;

      for (final song in rawSongs) {
        if (isClosed) return;
        if (song is! Map) continue;
        final path = song['path'];
        if (path is! String || path.isEmpty) continue;

        bool exists;
        try {
          exists = await File(path).exists();
        } catch (e) {
          AppLogger.error(
            'download',
            'Could not check downloaded file',
            error: e,
          );
          continue;
        }
        if (isClosed) return;

        if (!exists && song['status'] == 'DOWNLOADED') {
          final videoId = song['videoId'];
          if (videoId == null) continue;
          try {
            await _manager.updateStatus(videoId.toString(), 'DELETED');
          } catch (e) {
            AppLogger.error(
              'download',
              'Could not mark download as deleted',
              error: e,
            );
          }
        }
      }
    } catch (e) {
      AppLogger.error(
        'download',
        'Could not verify playlist integrity',
        error: e,
      );
    }
  }

  Future<void> removeSong(Map song) async {
    await _manager.deleteSong(key: song['videoId'], playlistId: playlistId);
  }

  Map getCleanSong(Map song) {
    return _manager.getCleanSong(song);
  }

  List? getDownloadedSongs(String? playlistId) {
    return _manager.getDownloadedSongs(playlistId);
  }

  Future<void> restoreDownloads(List<Map> songs) async {
    await _manager.restoreDownloads(songs: songs);
  }

  @override
  Future<void> close() {
    _manager.playlistsNotifier.removeListener(_listener);
    return super.close();
  }
}
