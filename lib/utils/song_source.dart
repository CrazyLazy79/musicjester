/// Where a song comes from. Decides which player features apply to it.
enum SongSource {
  youtube,
  radio,
  local,
  remote,
  online;

  bool get isYoutube => this == SongSource.youtube;
  bool get isRadio => this == SongSource.radio;
  bool get isLocal => this == SongSource.local;
  bool get isRemote => this == SongSource.remote;
  bool get isOnline => this == SongSource.online;

  /// Can be added to favourites.
  bool get supportsFavourites => isYoutube;

  /// Can be downloaded for offline use.
  bool get supportsDownload => isYoutube;

  /// Can be opened in VLC.
  bool get supportsVlc => isYoutube;

  /// Can be shared.
  bool get supportsShare => isYoutube;

  /// Shows the "more" button and its player options menu.
  bool get supportsPlayerOptions => isYoutube || isRadio;

  /// Counts a play in YouTube Music stats.
  bool get countsPlayStats => isYoutube;

  /// Is saved in the playback queue for resume after a restart.
  /// Radio streams have no saved position, so they are not saved.
  bool get savesPlaybackQueue => !isRadio;

  /// Is added to the History list.
  bool get savesHistory => isYoutube;

  /// Loads related songs at the end of the queue.
  bool get supportsAutofetch => isYoutube;

  /// Sends now-playing and scrobbles to Last.fm.
  bool get supportsScrobbling => !isRadio;
}

/// Reads the source flags from a song map or MediaItem extras.
SongSource songSourceOf(Map? song) {
  if (song == null) return SongSource.youtube;
  if (song['radio'] == true) return SongSource.radio;
  if (song['local'] == true) return SongSource.local;
  final online = song['online'];
  if (online is String && online.isNotEmpty) return SongSource.online;
  if (song['remote'] == true) return SongSource.remote;
  return SongSource.youtube;
}
