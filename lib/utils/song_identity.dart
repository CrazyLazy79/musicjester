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
