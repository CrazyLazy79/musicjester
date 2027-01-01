/// Stable identity for one song map, so rebuilt maps still match.
///
/// Uses the video ID first, then other source-specific IDs and paths. Returns
/// null when the song has no stable field.
String? songIdentity(Map song) {
  final videoId = song['videoId']?.toString().trim() ?? '';
  if (videoId.isNotEmpty) return 'id:$videoId';
  for (final key in const [
    'remoteId',
    'radioUuid',
    'filePath',
    'path',
    'streamUrl',
  ]) {
    final value = song[key]?.toString().trim() ?? '';
    if (value.isNotEmpty) return '$key:$value';
  }
  return null;
}

String _normalizeSongText(Object? value) {
  return (value?.toString() ?? '').trim().toLowerCase().replaceAll(
    RegExp(r'\s+'),
    ' ',
  );
}

/// The artist name from common song fields, without album or duration text.
String songArtistText(Map song) {
  for (final key in const ['artist', 'artistName']) {
    final value = song[key]?.toString().trim() ?? '';
    if (value.isNotEmpty) return value;
  }
  final artists = song['artists'];
  if (artists is List) {
    final names = artists
        .map((artist) => artist is Map ? artist['name'] : artist)
        .map((name) => name?.toString().trim() ?? '')
        .where((name) => name.isNotEmpty)
        .join(', ');
    if (names.isNotEmpty) return names;
  }
  // A local song's subtitle starts with its album when it has no artist tag.
  if (song['local'] == true || song['filePath'] != null) return '';
  final subtitle = song['subtitle']?.toString() ?? '';
  if (subtitle.isNotEmpty) {
    final first = subtitle.split('•').first.trim();
    return first.toLowerCase() == 'unknown artist' ? '' : first;
  }
  return '';
}

/// Key for the same song across different video IDs and local files.
///
/// It is null when the song has no title or no artist.
String? songDuplicateKey(Map song) {
  final title = _normalizeSongText(song['title']);
  final artist = _normalizeSongText(songArtistText(song));
  if (title.isEmpty || artist.isEmpty) return null;
  return 'song:$title|$artist';
}
