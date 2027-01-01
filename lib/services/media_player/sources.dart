part of '../media_player.dart';

mixin _MediaPlayerSources on _MediaPlayerBase {
  /// Allows secure stream URLs, or plain HTTP only for a local server.
  Uri _validatedStreamUri(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null || uri.host.isEmpty) {
      throw Exception('This stream URL is not valid.');
    }
    if (!isSecureOrLocalUrl(value)) {
      throw Exception('This stream URL is not secure.');
    }
    return uri;
  }

  @override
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
      final uri = _validatedStreamUri(streamUrl);
      final tag = MediaItem(
        id: song['videoId'] ?? 'radio',
        title: song['title'] ?? 'Radio',
        artist: song['subtitle'],
        extras: song,
      );
      return AudioSource.uri(uri, tag: tag);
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
    if (source == SongSource.online) {
      final streamUrl = song['streamUrl']?.toString() ?? '';
      if (streamUrl.isEmpty) {
        throw Exception('Free music track has no stream URL.');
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
      final uri = _validatedStreamUri(streamUrl);
      final tag = MediaItem(
        id: song['videoId'] ?? 'online',
        title: song['title'] ?? 'Unknown title',
        artist: song['artist']?.toString(),
        album: song['albumName']?.toString(),
        artUri: allowedNetworkUri(artUrl),
        extras: song,
      );
      return AudioSource.uri(uri, tag: tag);
    }
    if (source == SongSource.remote) {
      final remoteId = song['remoteId']?.toString() ?? '';
      if (remoteId.isEmpty) {
        throw Exception('Server track has no server ID.');
      }
      final remote = GetIt.I.isRegistered<RemoteMusicService>()
          ? GetIt.I<RemoteMusicService>()
          : null;
      final streamUrl = remote?.streamUrlForTrack(remoteId) ?? '';
      if (streamUrl.isEmpty) {
        throw Exception('Connect to your music server to play this track.');
      }
      if (await NetworkStatus.isOffline()) {
        throw const OfflinePlaybackException();
      }
      final hydrated = remote!.hydrateRemoteSong(song);
      final thumbnails = hydrated['thumbnails'];
      final artUrl =
          thumbnails is List &&
              thumbnails.isNotEmpty &&
              thumbnails.first is Map &&
              thumbnails.first['url'] != null
          ? thumbnails.first['url'].toString()
          : '';
      final uri = _validatedStreamUri(streamUrl);
      final tag = MediaItem(
        id: hydrated['videoId'] ?? 'remote',
        title: hydrated['title'] ?? 'Unknown title',
        artist: hydrated['artist']?.toString(),
        album: hydrated['albumName']?.toString(),
        artUri: allowedNetworkUri(artUrl),
        extras: hydrated,
      );
      return AudioSource.uri(uri, tag: tag);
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
      artUri: allowedNetworkUri(artUrl),
      artist: artists is List
          ? artists
                .map((artist) => artist is Map ? artist['name'] : artist)
                .where((name) => name != null)
                .join(',')
          : null,
      extras: song,
    );

    final downloadManager = GetIt.I<DownloadManager>();
    final downloadSong = downloadManager.getDownload(song['videoId']);
    String? downloadedPath;
    if (downloadSong != null && downloadSong['status'] == 'DOWNLOADED') {
      final exactPath = downloadSong['path']?.toString() ?? '';
      if (exactPath.trim().isNotEmpty && await File(exactPath).exists()) {
        downloadedPath = exactPath;
      }
    }
    // A copy with a different video ID can still match by title and artist.
    // Use it like an exact download when offline or when downloads come first.
    if (downloadedPath == null) {
      final copy = downloadManager.findExistingCopy(
        Map<String, dynamic>.from(song),
      );
      if (copy != null &&
          copy.kind != DownloadDuplicateKind.downloading &&
          copy.path.trim().isNotEmpty &&
          await File(copy.path).exists()) {
        downloadedPath = copy.path;
      }
    }
    final bool isDownloaded = downloadedPath != null;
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
    final audioServer = GetIt.I.isRegistered<AudioStreamServer>()
        ? GetIt.I<AudioStreamServer>()
        : null;
    final serverUrl = audioServer != null && !audioServer.isClosed
        ? audioServer.url.toString()
        : null;
    if (serverUrl != null) {
      return AudioSource.uri(
        Uri.parse(
          '$serverUrl?id=${Uri.encodeComponent(song['videoId'])}'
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

  @override
  Future<List<AudioSource>> _getAudioSources(List songs) async {
    return await Future.wait(
      songs.map((song) async {
        final mapSong = Map<String, dynamic>.from(song);
        return await _getAudioSource(mapSong);
      }),
    );
  }

  @override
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
}
