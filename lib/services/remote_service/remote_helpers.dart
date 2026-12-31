part of '../remote_music_service.dart';

List _asList(dynamic value) {
  if (value is List) return value;
  if (value is Map) return [value];
  return const [];
}

String _joinArtists(dynamic artists) {
  if (artists is! List) return '';
  return artists
      .map((artist) => artist?.toString().trim() ?? '')
      .where((name) => name.isNotEmpty)
      .join(', ');
}

bool _jellyfinHasImage(Map raw) {
  final tags = raw['ImageTags'];
  return tags is Map && tags['Primary'] != null;
}

dynamic _tryDecode(http.Response response) {
  try {
    return jsonDecode(utf8.decode(response.bodyBytes));
  } catch (_) {
    return null;
  }
}

String _md5(String value) => md5.convert(utf8.encode(value)).toString();

String _makeSalt() {
  const chars =
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  final random = Random.secure();
  return List.generate(12, (_) => chars[random.nextInt(chars.length)]).join();
}
