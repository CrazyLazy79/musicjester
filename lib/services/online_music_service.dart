import 'dart:convert';

import 'package:http/http.dart' as http;

import '../utils/url_policy.dart';

/// A problem while reading a free music source.
class OnlineMusicException implements Exception {
  final String message;
  const OnlineMusicException(this.message);

  @override
  String toString() => message;
}

/// Free music sources that work without an account.
enum OnlineSource {
  audius('Audius', 'Full songs from independent artists'),
  openverse('Openverse', 'Creative Commons audio'),
  archive('Internet Archive', 'Live concerts and public recordings'),
  deezer('Deezer 30s', 'Short previews only'),
  ccmixter('ccMixter', 'Remixes and samples under Creative Commons'),
  jamendo('Jamendo', 'Free music from independent artists');

  final String label;
  final String note;
  const OnlineSource(this.label, this.note);

  bool get isPreviewOnly => this == OnlineSource.deezer;
}

/// One track from a free music source.
class OnlineTrack {
  final OnlineSource source;
  final String id;
  final String title;
  final String artist;
  final String album;
  final String? streamUrl;
  final String? thumbnail;
  final int? durationSeconds;

  const OnlineTrack({
    required this.source,
    required this.id,
    required this.title,
    required this.artist,
    this.album = '',
    this.streamUrl,
    this.thumbnail,
    this.durationSeconds,
  });

  /// Turns the track into a song map for the player.
  Map<String, dynamic> toSong({String? streamUrl}) {
    final url = streamUrl ?? this.streamUrl;
    return <String, dynamic>{
      'videoId': 'online:${source.name}:$id',
      'remote': true,
      'online': source.name,
      'streamUrl': url,
      'title': title,
      'artist': artist,
      if (album.isNotEmpty) 'albumName': album,
      'subtitle': source.isPreviewOnly
          ? '$artist • 30 second preview'
          : '$artist • ${source.label}',
      if (thumbnail != null && thumbnail!.isNotEmpty)
        'thumbnails': [
          {'url': thumbnail},
        ],
    };
  }
}

/// Searches free music sources and resolves their stream URLs.
class OnlineMusicService {
  OnlineMusicService({
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
    this.audiusBaseUrl = 'https://api.audius.co',
    this.openverseBaseUrl = 'https://api.openverse.org',
    this.archiveBaseUrl = 'https://archive.org',
    this.deezerBaseUrl = 'https://api.deezer.com',
    this.ccmixterBaseUrl = 'https://ccmixter.org',
    this.jamendoBaseUrl = 'https://api.jamendo.com',
    String? Function()? jamendoClientId,
  }) : _client = client ?? http.Client(),
       _jamendoClientId = jamendoClientId ?? (() => null);

  final http.Client _client;
  final String? Function() _jamendoClientId;
  final Duration timeout;
  final String audiusBaseUrl;
  final String openverseBaseUrl;
  final String archiveBaseUrl;
  final String deezerBaseUrl;
  final String ccmixterBaseUrl;
  final String jamendoBaseUrl;

  /// True when the user has saved a Jamendo client ID.
  bool get hasJamendoKey => (_jamendoClientId()?.trim().isNotEmpty ?? false);

  static const int resultLimit = 25;
  static const Map<String, String> headers = {
    'User-Agent': 'MusicJester/2.0',
  };

  Future<List<OnlineTrack>> search(OnlineSource source, String query) async {
    final text = query.trim();
    if (text.isEmpty) return const [];
    if (source == OnlineSource.jamendo && !hasJamendoKey) {
      throw const OnlineMusicException(
        'Add your free Jamendo client ID first.',
      );
    }
    try {
      switch (source) {
        case OnlineSource.audius:
          return await _searchAudius(text);
        case OnlineSource.openverse:
          return await _searchOpenverse(text);
        case OnlineSource.archive:
          return await _searchArchive(text);
        case OnlineSource.deezer:
          return await _searchDeezer(text);
        case OnlineSource.ccmixter:
          return await _searchCcmixter(text);
        case OnlineSource.jamendo:
          return await _searchJamendo(text);
      }
    } on OnlineMusicException {
      rethrow;
    } catch (_) {
      throw OnlineMusicException(
        'Could not load ${source.label}. Check your connection.',
      );
    }
  }

  /// Returns a direct media URL for [track]. Only Archive needs a lookup.
  Future<String?> resolveStreamUrl(OnlineTrack track) async {
    if (track.source != OnlineSource.archive) return track.streamUrl;
    final meta = await _getJson(
      Uri.parse(
        '$archiveBaseUrl/metadata/${Uri.encodeComponent(track.id)}',
      ),
      {},
    );
    return _archiveMp3Url(track.id, meta['files']);
  }

  Future<List<OnlineTrack>> _searchAudius(String query) async {
    final json = await _getJson(
      Uri.parse('$audiusBaseUrl/v1/tracks/search'),
      {
        'query': query,
        'limit': '$resultLimit',
        'app_name': 'MusicJester',
      },
    );
    return _parseList(json['data'], (item) {
      final id = item['id']?.toString() ?? '';
      if (id.isEmpty) return null;
      final artwork = item['artwork'];
      final user = item['user'];
      return OnlineTrack(
        source: OnlineSource.audius,
        id: id,
        title: item['title']?.toString() ?? 'Unknown title',
        artist: user is Map ? (user['name']?.toString() ?? '') : '',
        thumbnail: artwork is Map
            ? _safeThumbnail(artwork['150x150'])
            : null,
        durationSeconds: _intValue(item['duration']),
        streamUrl: '$audiusBaseUrl/v1/tracks/$id/stream?app_name=MusicJester',
      );
    });
  }

  Future<List<OnlineTrack>> _searchOpenverse(String query) async {
    final json = await _getJson(
      Uri.parse('$openverseBaseUrl/v1/audio/'),
      {'q': query, 'page_size': '$resultLimit'},
    );
    return _parseList(json['results'], (item) {
      final url = item['url']?.toString();
      if (url == null || url.isEmpty) return null;
      final duration = _intValue(item['duration']);
      return OnlineTrack(
        source: OnlineSource.openverse,
        id: item['id']?.toString() ?? '',
        title: item['title']?.toString() ?? 'Unknown title',
        artist: item['creator']?.toString() ?? '',
        streamUrl: url,
        thumbnail: _safeThumbnail(item['thumbnail']),
        durationSeconds: duration == null ? null : duration ~/ 1000,
      );
    });
  }

  Future<List<OnlineTrack>> _searchArchive(String query) async {
    final safeQuery = query.replaceAll(RegExp(r'[()"]'), ' ').trim();
    final q = Uri.encodeQueryComponent('collection:etree AND ($safeQuery)');
    final uri = Uri.parse(
      '$archiveBaseUrl/advancedsearch.php?q=$q'
      '&fl[]=identifier&fl[]=title&fl[]=creator'
      '&rows=$resultLimit&output=json',
    );
    final json = await _getJson(uri, {});
    final response = json['response'];
    return _parseList(response is Map ? response['docs'] : null, (item) {
      final id = item['identifier']?.toString() ?? '';
      if (id.isEmpty) return null;
      final creator = item['creator'];
      return OnlineTrack(
        source: OnlineSource.archive,
        id: id,
        title: item['title']?.toString() ?? 'Unknown title',
        artist: creator is List
            ? creator.join(', ')
            : (creator?.toString() ?? ''),
      );
    });
  }

  Future<List<OnlineTrack>> _searchDeezer(String query) async {
    final json = await _getJson(
      Uri.parse('$deezerBaseUrl/search'),
      {'q': query, 'limit': '$resultLimit'},
    );
    return _parseList(json['data'], (item) {
      final url = item['preview']?.toString();
      if (url == null || url.isEmpty) return null;
      final artist = item['artist'];
      final album = item['album'];
      return OnlineTrack(
        source: OnlineSource.deezer,
        id: item['id']?.toString() ?? '',
        title: item['title']?.toString() ?? 'Unknown title',
        artist: artist is Map ? (artist['name']?.toString() ?? '') : '',
        album: album is Map ? (album['title']?.toString() ?? '') : '',
        thumbnail: album is Map ? _safeThumbnail(album['cover_small']) : null,
        durationSeconds: _intValue(item['duration']),
        streamUrl: url,
      );
    });
  }

  Future<List<OnlineTrack>> _searchCcmixter(String query) async {
    final data = await _getDecoded(
      Uri.parse('$ccmixterBaseUrl/api/query'),
      {'f': 'json', 'tags': query, 'limit': '$resultLimit'},
    );
    return _parseList(data, (item) {
      final id = item['upload_id']?.toString() ?? '';
      if (id.isEmpty) return null;
      final files = item['files'];
      Map? audioFile;
      if (files is List) {
        for (final file in files) {
          if (file is! Map || file['download_url'] == null) continue;
          final format = file['file_format_info'];
          final mime = format is Map ? format['mime_type']?.toString() : null;
          audioFile ??= file;
          if (mime == 'audio/mpeg') {
            audioFile = file;
            break;
          }
        }
      }
      final url = audioFile?['download_url']?.toString();
      if (url == null || url.isEmpty) return null;
      final info = audioFile?['file_format_info'];
      return OnlineTrack(
        source: OnlineSource.ccmixter,
        id: id,
        title: item['upload_name']?.toString() ?? 'Unknown title',
        artist: item['user_name']?.toString() ?? '',
        streamUrl: url,
        durationSeconds: info is Map
            ? _parseDuration(info['ps']?.toString())
            : null,
      );
    });
  }

  Future<List<OnlineTrack>> _searchJamendo(String query) async {
    final key = _jamendoClientId()?.trim() ?? '';
    final json = await _getJson(
      Uri.parse('$jamendoBaseUrl/v3.0/tracks/'),
      {
        'client_id': key,
        'format': 'json',
        'limit': '$resultLimit',
        'search': query,
        'audioformat': 'mp32',
        'include': 'musicinfo',
      },
    );
    final headers = json['headers'];
    if (headers is Map &&
        headers['status'] != null &&
        headers['status'] != 'success') {
      throw const OnlineMusicException(
        'Jamendo did not accept the request. Check your client ID.',
      );
    }
    return _parseList(json['results'], (item) {
      final url = item['audio']?.toString();
      if (url == null || url.isEmpty) return null;
      return OnlineTrack(
        source: OnlineSource.jamendo,
        id: item['id']?.toString() ?? '',
        title: item['name']?.toString() ?? 'Unknown title',
        artist: item['artist_name']?.toString() ?? '',
        album: item['album_name']?.toString() ?? '',
        thumbnail: _safeThumbnail(item['image']),
        durationSeconds: _intValue(item['duration']),
        streamUrl: url,
      );
    });
  }

  String? _safeThumbnail(Object? raw) {
    final url = allowedNetworkUrl(raw);
    return url.isEmpty ? null : url;
  }

  String? _archiveMp3Url(String id, dynamic files) {
    if (files is! List) return null;
    for (final file in files) {
      if (file is! Map) continue;
      final name = file['name']?.toString() ?? '';
      if (!name.toLowerCase().endsWith('.mp3')) continue;
      final encodedName = name.split('/').map(Uri.encodeComponent).join('/');
      return '$archiveBaseUrl/download/${Uri.encodeComponent(id)}/$encodedName';
    }
    return null;
  }

  List<OnlineTrack> _parseList(
    dynamic data,
    OnlineTrack? Function(Map item) parse,
  ) {
    if (data is! List) return const [];
    final tracks = <OnlineTrack>[];
    for (final item in data) {
      if (item is! Map) continue;
      final track = parse(item);
      if (track != null) tracks.add(track);
    }
    return tracks;
  }

  int? _intValue(dynamic value) => value is num ? value.toInt() : null;

  int? _parseDuration(String? text) {
    final parts = text?.split(':') ?? const [];
    if (parts.length != 2) return null;
    final minutes = int.tryParse(parts[0]);
    final seconds = int.tryParse(parts[1]);
    if (minutes == null || seconds == null) return null;
    return minutes * 60 + seconds;
  }

  Future<Map<String, dynamic>> _getJson(
    Uri uri,
    Map<String, String> query,
  ) async {
    final decoded = await _getDecoded(uri, query);
    if (decoded is! Map) {
      throw const FormatException('Expected a JSON object');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<dynamic> _getDecoded(Uri uri, Map<String, String> query) async {
    final target = query.isEmpty ? uri : uri.replace(queryParameters: query);
    final response = await _client.get(target, headers: headers).timeout(timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw OnlineMusicException('Server returned ${response.statusCode}.');
    }
    return jsonDecode(response.body);
  }
}
