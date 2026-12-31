part of '../remote_music_service.dart';

/// A problem while talking to a Jellyfin or Subsonic music server.
class RemoteMusicException implements Exception {
  final String message;
  const RemoteMusicException(this.message);

  @override
  String toString() => message;
}

/// The kind of API the connected server speaks.
enum RemoteServerKind { subsonic, jellyfin }

/// One album on the connected music server.
class RemoteAlbum {
  final String id;
  final String name;
  final String artist;
  final int songCount;
  final int? year;
  final String? coverUrl;

  const RemoteAlbum({
    required this.id,
    required this.name,
    this.artist = '',
    this.songCount = 0,
    this.year,
    this.coverUrl,
  });
}

/// One track on the connected music server.
class RemoteTrack {
  final String id;
  final String title;
  final String artist;
  final String albumName;
  final String albumId;
  final String? coverUrl;
  final Duration? duration;

  const RemoteTrack({
    required this.id,
    required this.title,
    this.artist = '',
    this.albumName = '',
    this.albumId = '',
    this.coverUrl,
    this.duration,
  });
}

/// One artist on the connected music server.
class RemoteArtist {
  final String id;
  final String name;
  final int albumCount;
  final String? imageUrl;

  const RemoteArtist({
    required this.id,
    required this.name,
    this.albumCount = 0,
    this.imageUrl,
  });
}

/// One playlist on the connected music server.
class RemotePlaylist {
  final String id;
  final String name;
  final int songCount;
  final String? coverUrl;

  const RemotePlaylist({
    required this.id,
    required this.name,
    this.songCount = 0,
    this.coverUrl,
  });
}

/// One page of albums from the connected music server.
class RemoteAlbumPageResult {
  final List<RemoteAlbum> albums;
  final bool hasMore;

  const RemoteAlbumPageResult({required this.albums, required this.hasMore});
}
