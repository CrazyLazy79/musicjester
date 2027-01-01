import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;

import 'secret_box.dart';

part 'remote_service/remote_models.dart';
part 'remote_service/remote_helpers.dart';

/// Connects to a Jellyfin or Subsonic-style server (Navidrome, Airsonic, ...).
///
/// The server URL is the same for both. Login first tries the Subsonic API
/// (`/rest/ping.view`). When that is not present, it tries the Jellyfin API
/// (`/Users/AuthenticateByName`). The login is saved so it survives a restart.
class RemoteMusicService extends ChangeNotifier {
  RemoteMusicService({
    http.Client? client,
    Box? box,
    SecretBox? secretBox,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client(),
       _box = box,
       _secretBox = secretBox {
    if (_loadSaved()) {
      unawaited(_save());
    }
  }

  static const String boxName = 'REMOTE_MUSIC';
  static const String clientVersion = '2.0.18';
  static const String subsonicApiVersion = '1.16.1';

  final http.Client _client;
  final Box? _box;
  final SecretBox? _secretBox;
  final Duration timeout;

  RemoteServerKind? _kind;
  String? _serverUrl;
  String? _username;
  String? _token;
  String? _salt;
  String? _userId;
  bool _connecting = false;

  static Future<RemoteMusicService> create({
    http.Client? client,
    Duration timeout = const Duration(seconds: 15),
    File? keyFile,
    SecretBox? secretBox,
  }) async {
    final box = await Hive.openBox(boxName);
    final cipher = secretBox ?? await SecretBox.load(file: keyFile);
    return RemoteMusicService(
      client: client,
      box: box,
      secretBox: cipher,
      timeout: timeout,
    );
  }

  bool get connecting => _connecting;
  bool get isLoggedIn =>
      _kind != null &&
      (_serverUrl?.isNotEmpty ?? false) &&
      (_token?.isNotEmpty ?? false);
  RemoteServerKind? get kind => _kind;
  String? get serverUrl => _serverUrl;
  String? get username => _username;
  String get serverName =>
      _kind == RemoteServerKind.jellyfin ? 'Jellyfin' : 'Subsonic';

  /// The host name of the connected server, or null when not connected.
  String? get serverHost {
    final url = _serverUrl;
    if (url == null) return null;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return url;
    return uri.hasPort ? '${uri.host}:${uri.port}' : uri.host;
  }

  /// Cleans a typed server address and adds `https://` when no scheme is given.
  /// Also removes pasted web UI parts such as `/web/index.html` or `/app/`.
  static String normalizeServerUrl(String input) {
    var value = input.trim();
    if (value.isEmpty) {
      throw const RemoteMusicException('Enter a server URL.');
    }
    final hash = value.indexOf('#');
    if (hash >= 0) value = value.substring(0, hash).trim();
    final query = value.indexOf('?');
    if (query >= 0) value = value.substring(0, query).trim();
    if (value.isEmpty) {
      throw const RemoteMusicException('Enter a server URL.');
    }
    if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(value)) {
      value = 'https://$value';
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw const RemoteMusicException('Enter a valid server URL.');
    }
    if (uri.scheme == 'http' && !isLocalServerHost(uri.host)) {
      throw const RemoteMusicException(
        'Use https:// for a server on the internet. Plain http:// is only '
        'allowed for local addresses.',
      );
    }
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    // Drop common web player paths: /web, /web/index.html, /web/home.html,
    // /app, /app/, and a bare /index.html.
    final lower = value.toLowerCase();
    final webUi = RegExp(
      r'/(web|app)(/(index\.html?|home\.html?))?$',
    ).firstMatch(lower);
    if (webUi != null) {
      value = value.substring(0, webUi.start);
    } else {
      final indexPage = RegExp(r'/index\.html?$').firstMatch(lower);
      if (indexPage != null) {
        value = value.substring(0, indexPage.start);
      }
    }
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }

  /// True for names and addresses on this machine or the local network.
  /// Plain http:// is accepted only for these.
  static bool isLocalServerHost(String host) {
    final h = host.toLowerCase();
    if (h.isEmpty) return false;
    if (h == 'localhost' || h.endsWith('.localhost') || h.endsWith('.local')) {
      return true;
    }
    if (h.contains(':')) {
      if (h == '::1') return true;
      // Only IPv6 unique local (fc00::/7) and link-local (fe80::/10).
      final address = InternetAddress.tryParse(h.split('%').first);
      if (address == null || address.type != InternetAddressType.IPv6) {
        return false;
      }
      final bytes = address.rawAddress;
      if (bytes.length != 16) return false;
      final first = bytes[0];
      final second = bytes[1];
      if ((first & 0xfe) == 0xfc) return true;
      return first == 0xfe && (second & 0xc0) == 0x80;
    }
    // A single label name such as "navidrome" is usually a LAN machine.
    if (!h.contains('.')) return true;
    final parts = h.split('.');
    if (parts.length != 4) return false;
    final numbers = <int>[];
    for (final part in parts) {
      final n = int.tryParse(part);
      if (n == null || n < 0 || n > 255) return false;
      numbers.add(n);
    }
    if (numbers[0] == 127 || numbers[0] == 10) return true;
    if (numbers[0] == 192 && numbers[1] == 168) return true;
    if (numbers[0] == 172 && numbers[1] >= 16 && numbers[1] <= 31) return true;
    if (numbers[0] == 169 && numbers[1] == 254) return true;
    return false;
  }

  /// Adds the current login to cover URLs from a saved queue song.
  /// Saved songs carry no login values and no stream URL.
  Map<String, dynamic> hydrateRemoteSong(Map<String, dynamic> song) {
    final copy = Map<String, dynamic>.from(song);
    copy.remove('streamUrl');
    if (!isLoggedIn) return copy;
    final thumbnails = copy['thumbnails'];
    if (thumbnails is! List) return copy;
    copy['thumbnails'] = thumbnails.map((thumbnail) {
      if (thumbnail is! Map) return thumbnail;
      final item = Map<String, dynamic>.from(thumbnail);
      final rawUrl = item['url'];
      if (rawUrl is String && rawUrl.isNotEmpty) {
        item['url'] = _remoteImageUrlWithAuth(rawUrl);
      }
      return item;
    }).toList();
    return copy;
  }

  /// Adds the current login to a cover URL when it points to this server.
  /// Saved queue cover URLs lost their login values before they were saved.
  String _remoteImageUrlWithAuth(String rawUrl) {
    final uri = Uri.tryParse(rawUrl);
    final serverUrl = _serverUrl;
    if (uri == null || serverUrl == null) return rawUrl;
    final server = Uri.tryParse(serverUrl);
    if (server == null ||
        uri.scheme != server.scheme ||
        uri.host != server.host ||
        uri.port != server.port) {
      return rawUrl;
    }
    switch (_kind!) {
      case RemoteServerKind.subsonic:
        if (!uri.path.endsWith('/getCoverArt.view')) return rawUrl;
        final params = <String, String>{
          for (final entry in uri.queryParameters.entries)
            if (!const {'u', 't', 's'}.contains(entry.key))
              entry.key: entry.value,
          ..._subsonicAuthParams(),
        };
        return _subsonicUri(serverUrl, 'getCoverArt.view', params).toString();
      case RemoteServerKind.jellyfin:
        if (!uri.path.contains('/Images/')) return rawUrl;
        final params = <String, String>{
          for (final entry in uri.queryParameters.entries)
            if (entry.key != 'api_key') entry.key: entry.value,
          'api_key': _token ?? '',
        };
        return uri.replace(queryParameters: params).toString();
    }
  }

  /// Reads the saved login. Returns true when an old plain-text token was
  /// found and must be saved again in encrypted form.
  bool _loadSaved() {
    final box = _box;
    if (box == null) return false;
    final kindName = box.get('KIND')?.toString();
    final url = box.get('URL')?.toString();
    final storedToken = box.get('TOKEN')?.toString();
    if ((kindName == 'subsonic' || kindName == 'jellyfin') &&
        url != null &&
        url.isNotEmpty &&
        storedToken != null &&
        storedToken.isNotEmpty) {
      var token = storedToken;
      var needsSave = false;
      final cipher = _secretBox;
      if (cipher != null) {
        if (storedToken.startsWith(SecretBox.versionPrefix)) {
          final plain = cipher.decrypt(storedToken);
          // A token made with another device key cannot be used. Ask for
          // the login again instead of sending broken data.
          if (plain == null) return false;
          token = plain;
        } else {
          // Login saved by an older app version without a key. Encrypt it.
          needsSave = true;
        }
      }
      _kind = kindName == 'jellyfin'
          ? RemoteServerKind.jellyfin
          : RemoteServerKind.subsonic;
      _serverUrl = url;
      _username = box.get('USERNAME')?.toString();
      _token = token;
      _salt = box.get('SALT')?.toString();
      _userId = box.get('USER_ID')?.toString();
      return needsSave;
    }
    return false;
  }

  Future<void> _save() async {
    final box = _box;
    if (box == null) return;
    final token = _token;
    final cipher = _secretBox;
    // A temporary device key cannot be read after this run. Keep the token
    // in the old plain-text form so the next start with a working key can
    // encrypt it, instead of overwriting it with unreadable data.
    final savedToken = token == null || token.isEmpty
        ? token
        : cipher != null && cipher.canPersist
        ? cipher.encrypt(token)
        : token;
    await box.put('KIND', _kind?.name);
    await box.put('URL', _serverUrl);
    await box.put('USERNAME', _username);
    await box.put('TOKEN', savedToken);
    await box.put('SALT', _salt);
    await box.put('USER_ID', _userId);
  }

  /// Logs in to the server and saves the login.
  Future<void> connect({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    if (_connecting) return;
    final url = normalizeServerUrl(serverUrl);
    final user = username.trim();
    if (user.isEmpty) {
      throw const RemoteMusicException('Enter your username.');
    }
    if (password.isEmpty) {
      throw const RemoteMusicException('Enter your password.');
    }

    _connecting = true;
    notifyListeners();
    try {
      final salt = _makeSalt();
      final token = _md5(password + salt);

      // 1. Try the Subsonic API first (Navidrome, Airsonic, Gonic, ...).
      final pingUri = _subsonicUri(url, 'ping.view', {
        'u': user,
        't': token,
        's': salt,
        'v': subsonicApiVersion,
        'c': 'MusicJester',
        'f': 'json',
      });
      final pingResponse = await _request(
        () => _client.get(pingUri, headers: {'Accept': 'application/json'}),
      );
      if (pingResponse.statusCode == 200) {
        final pingJson = _tryDecode(pingResponse);
        final subsonic = pingJson is Map ? pingJson['subsonic-response'] : null;
        if (subsonic is Map) {
          if (subsonic['status'] == 'ok') {
            await _completeLogin(
              kind: RemoteServerKind.subsonic,
              url: url,
              username: user,
              token: token,
              salt: salt,
              userId: null,
            );
            return;
          }
          final error = subsonic['error'];
          final code = error is Map ? int.tryParse('${error['code']}') : null;
          if (code == 40 || code == 41 || code == 44) {
            throw const RemoteMusicException('Wrong username or password.');
          }
          final message = error is Map ? error['message']?.toString() : null;
          throw RemoteMusicException(
            message != null && message.isNotEmpty
                ? message
                : 'The server refused the login.',
          );
        }
      }

      // 2. Try the Jellyfin API.
      final authUri = Uri.parse('$url/Users/AuthenticateByName');
      final authResponse = await _request(
        () => _client.post(
          authUri,
          headers: {
            'Authorization':
                'MediaBrowser Client="Music Jester", Device="Music Jester", '
                'DeviceId="music-jester", Version="$clientVersion"',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'Username': user, 'Pw': password}),
        ),
      );
      if (authResponse.statusCode == 401 || authResponse.statusCode == 403) {
        throw const RemoteMusicException('Wrong username or password.');
      }
      if (authResponse.statusCode == 200) {
        final json = _tryDecode(authResponse);
        final accessToken = json is Map
            ? json['AccessToken']?.toString()
            : null;
        final userId = json is Map && json['User'] is Map
            ? (json['User'] as Map)['Id']?.toString()
            : null;
        if (accessToken != null && accessToken.isNotEmpty) {
          await _completeLogin(
            kind: RemoteServerKind.jellyfin,
            url: url,
            username: user,
            token: accessToken,
            salt: null,
            userId: userId,
          );
          return;
        }
      }
      throw const RemoteMusicException(
        'Could not connect to this server. Check the URL and that it runs '
        'Jellyfin or Navidrome (Subsonic).',
      );
    } finally {
      _connecting = false;
      notifyListeners();
    }
  }

  Future<void> _completeLogin({
    required RemoteServerKind kind,
    required String url,
    required String username,
    required String token,
    required String? salt,
    required String? userId,
  }) async {
    _kind = kind;
    _serverUrl = url;
    _username = username;
    _token = token;
    _salt = salt;
    _userId = userId;
    await _save();
    notifyListeners();
  }

  /// Forgets the saved login.
  Future<void> logout() async {
    _kind = null;
    _serverUrl = null;
    _username = null;
    _token = null;
    _salt = null;
    _userId = null;
    final box = _box;
    if (box != null) {
      await box.deleteAll([
        'KIND',
        'URL',
        'USERNAME',
        'TOKEN',
        'SALT',
        'USER_ID',
      ]);
    }
    notifyListeners();
  }

  /// Loads all albums from the server, sorted by name.
  Future<List<RemoteAlbum>> fetchAlbums() async {
    if (!isLoggedIn) {
      throw const RemoteMusicException('Connect to a server first.');
    }
    const pageSize = 500;
    final albums = <RemoteAlbum>[];
    var offset = 0;
    while (true) {
      final page = await fetchAlbumsPage(offset: offset, limit: pageSize);
      albums.addAll(page.albums);
      if (!page.hasMore || offset >= 5000) break;
      offset += pageSize;
    }
    return albums;
  }

  /// Loads one page of albums, sorted by name.
  Future<RemoteAlbumPageResult> fetchAlbumsPage({
    int offset = 0,
    int limit = 50,
  }) async {
    if (!isLoggedIn) {
      throw const RemoteMusicException('Connect to a server first.');
    }
    final start = offset < 0 ? 0 : offset;
    final size = limit <= 0 ? 50 : limit;
    switch (_kind!) {
      case RemoteServerKind.subsonic:
        final body = await _subsonicGet('getAlbumList2.view', {
          'type': 'alphabeticalByName',
          'size': '$size',
          'offset': '$start',
        });
        final list = body['albumList2'] is Map
            ? (body['albumList2'] as Map)['album']
            : null;
        final page = _parseSubsonicAlbums(list);
        return RemoteAlbumPageResult(
          albums: page,
          hasMore: page.length >= size,
        );
      case RemoteServerKind.jellyfin:
        final body = await _jellyfinGet('/Items', {
          'IncludeItemTypes': 'MusicAlbum',
          'Recursive': 'true',
          'SortBy': 'SortName',
          'SortOrder': 'Ascending',
          'Limit': '$size',
          'StartIndex': '$start',
        });
        final page = _parseJellyfinAlbums(body['Items']);
        final total = int.tryParse('${body['TotalRecordCount'] ?? ''}');
        final hasMore = total != null
            ? start + page.length < total
            : page.length >= size;
        return RemoteAlbumPageResult(albums: page, hasMore: hasMore);
    }
  }

  /// Searches albums on the server by name. A blank query returns no albums.
  Future<List<RemoteAlbum>> searchAlbums(String query) async {
    final term = query.trim();
    if (term.isEmpty) return const [];
    if (!isLoggedIn) {
      throw const RemoteMusicException('Connect to a server first.');
    }
    const limit = 100;
    switch (_kind!) {
      case RemoteServerKind.subsonic:
        final body = await _subsonicGet('search3.view', {
          'query': term,
          'artistCount': '0',
          'albumCount': '$limit',
          'albumOffset': '0',
          'songCount': '0',
        });
        final list = body['searchResult3'] is Map
            ? (body['searchResult3'] as Map)['album']
            : null;
        return _parseSubsonicAlbums(list);
      case RemoteServerKind.jellyfin:
        final body = await _jellyfinGet('/Items', {
          'IncludeItemTypes': 'MusicAlbum',
          'Recursive': 'true',
          'SearchTerm': term,
          'SortBy': 'SortName',
          'SortOrder': 'Ascending',
          'Limit': '$limit',
        });
        return _parseJellyfinAlbums(body['Items']);
    }
  }

  /// Searches tracks on the server by title, artist or album. A blank query
  /// returns no tracks.
  Future<List<RemoteTrack>> searchTracks(String query) async {
    final term = query.trim();
    if (term.isEmpty) return const [];
    if (!isLoggedIn) {
      throw const RemoteMusicException('Connect to a server first.');
    }
    const limit = 50;
    switch (_kind!) {
      case RemoteServerKind.subsonic:
        final body = await _subsonicGet('search3.view', {
          'query': term,
          'artistCount': '0',
          'albumCount': '0',
          'songCount': '$limit',
          'songOffset': '0',
        });
        final list = body['searchResult3'] is Map
            ? (body['searchResult3'] as Map)['song']
            : null;
        return _parseSubsonicSongs(list);
      case RemoteServerKind.jellyfin:
        final body = await _jellyfinGet('/Items', {
          'IncludeItemTypes': 'Audio',
          'Recursive': 'true',
          'SearchTerm': term,
          'SortBy': 'SortName',
          'SortOrder': 'Ascending',
          'Limit': '$limit',
        });
        return _parseJellyfinTracks(body['Items'], '');
    }
  }

  /// Loads all artists from the server, sorted by name.
  Future<List<RemoteArtist>> fetchArtists() async {
    if (!isLoggedIn) {
      throw const RemoteMusicException('Connect to a server first.');
    }
    switch (_kind!) {
      case RemoteServerKind.subsonic:
        final body = await _subsonicGet('getArtists.view', {});
        final artists = body['artists'] is Map
            ? (body['artists'] as Map)['index']
            : null;
        return _parseSubsonicArtists(artists);
      case RemoteServerKind.jellyfin:
        final body = await _jellyfinGet('/Items', {
          'IncludeItemTypes': 'MusicArtist',
          'Recursive': 'true',
          'SortBy': 'SortName',
          'SortOrder': 'Ascending',
          'Limit': '500',
        });
        return _parseJellyfinArtists(body['Items']);
    }
  }

  /// Loads the albums of one artist, sorted by year and name.
  Future<List<RemoteAlbum>> fetchArtistAlbums(String artistId) async {
    if (!isLoggedIn) {
      throw const RemoteMusicException('Connect to a server first.');
    }
    final id = artistId.trim();
    if (id.isEmpty) {
      throw const RemoteMusicException('Missing artist id.');
    }
    switch (_kind!) {
      case RemoteServerKind.subsonic:
        final body = await _subsonicGet('getArtist.view', {'id': id});
        final artist = body['artist'];
        final albums = artist is Map ? artist['album'] : null;
        return _parseSubsonicAlbums(albums);
      case RemoteServerKind.jellyfin:
        final body = await _jellyfinGet('/Items', {
          'IncludeItemTypes': 'MusicAlbum',
          'Recursive': 'true',
          'ArtistIds': id,
          'SortBy': 'ProductionYear,SortName',
          'SortOrder': 'Ascending',
          'Limit': '500',
        });
        return _parseJellyfinAlbums(body['Items']);
    }
  }

  /// Loads all playlists from the server, sorted by name.
  Future<List<RemotePlaylist>> fetchPlaylists() async {
    if (!isLoggedIn) {
      throw const RemoteMusicException('Connect to a server first.');
    }
    switch (_kind!) {
      case RemoteServerKind.subsonic:
        final body = await _subsonicGet('getPlaylists.view', {});
        final playlists = body['playlists'] is Map
            ? (body['playlists'] as Map)['playlist']
            : null;
        return _parseSubsonicPlaylists(playlists);
      case RemoteServerKind.jellyfin:
        final body = await _jellyfinGet('/Items', {
          'IncludeItemTypes': 'Playlist',
          'Recursive': 'true',
          'SortBy': 'SortName',
          'SortOrder': 'Ascending',
          'Limit': '500',
        });
        return _parseJellyfinPlaylists(body['Items']);
    }
  }

  /// Loads the tracks of one playlist, in playlist order.
  Future<List<RemoteTrack>> fetchPlaylistTracks(String playlistId) async {
    if (!isLoggedIn) {
      throw const RemoteMusicException('Connect to a server first.');
    }
    final id = playlistId.trim();
    if (id.isEmpty) {
      throw const RemoteMusicException('Missing playlist id.');
    }
    switch (_kind!) {
      case RemoteServerKind.subsonic:
        final body = await _subsonicGet('getPlaylist.view', {'id': id});
        final playlist = body['playlist'];
        final entries = playlist is Map ? playlist['entry'] : null;
        final name = playlist is Map
            ? (playlist['name']?.toString() ?? '')
            : '';
        return _parseSubsonicSongs(entries, albumName: name);
      case RemoteServerKind.jellyfin:
        const pageSize = 500;
        final tracks = <RemoteTrack>[];
        var startIndex = 0;
        while (true) {
          final body = await _jellyfinGet(
            '/Playlists/${Uri.encodeComponent(id)}/Items',
            {'Limit': '$pageSize', 'StartIndex': '$startIndex'},
          );
          final page = _parseJellyfinTracks(body['Items'], '');
          tracks.addAll(page);
          final total = int.tryParse('${body['TotalRecordCount'] ?? ''}');
          final more = total != null
              ? startIndex + page.length < total
              : page.length >= pageSize;
          if (!more || page.isEmpty || startIndex >= 5000) break;
          startIndex += pageSize;
        }
        return tracks;
    }
  }

  /// Loads the tracks of one album, in track order.
  Future<List<RemoteTrack>> fetchAlbumTracks(String albumId) async {
    if (!isLoggedIn) {
      throw const RemoteMusicException('Connect to a server first.');
    }
    switch (_kind!) {
      case RemoteServerKind.subsonic:
        final body = await _subsonicGet('getAlbum.view', {'id': albumId});
        final album = body['album'];
        final songs = album is Map ? album['song'] : null;
        final albumName = album is Map ? (album['name']?.toString() ?? '') : '';
        final albumCover = album is Map
            ? (album['coverArt']?.toString() ?? '')
            : '';
        return _parseSubsonicSongs(
          songs,
          albumId: albumId,
          albumName: albumName,
          albumCover: albumCover,
        );
      case RemoteServerKind.jellyfin:
        const pageSize = 500;
        final tracks = <RemoteTrack>[];
        var startIndex = 0;
        while (true) {
          final body = await _jellyfinGet('/Items', {
            'ParentId': albumId,
            'IncludeItemTypes': 'Audio',
            'Recursive': 'true',
            'SortBy': 'ParentIndexNumber,IndexNumber',
            'SortOrder': 'Ascending',
            'Limit': '$pageSize',
            'StartIndex': '$startIndex',
          });
          final page = _parseJellyfinTracks(body['Items'], albumId);
          tracks.addAll(page);
          if (page.length < pageSize || startIndex >= 5000) break;
          startIndex += pageSize;
        }
        return tracks;
    }
  }

  /// Returns the full streaming URL for a track, with the login inside.
  String streamUrlForTrack(String trackId) {
    if (!isLoggedIn) return '';
    switch (_kind!) {
      case RemoteServerKind.subsonic:
        return _subsonicUri(_serverUrl!, 'stream.view', {
          ..._subsonicAuthParams(json: false),
          'id': trackId,
        }).toString();
      case RemoteServerKind.jellyfin:
        return Uri.parse(
              '$_serverUrl/Audio/${Uri.encodeComponent(trackId)}/stream',
            )
            .replace(
              queryParameters: {'static': 'true', 'api_key': _token ?? ''},
            )
            .toString();
    }
  }

  /// Turns a server track into a song map for the player.
  /// The map has no stream URL. The player builds the stream URL from the
  /// remote ID at play time, so a saved queue holds no login values.
  Map<String, dynamic> trackToSong(RemoteTrack track) {
    final details = <String>[
      if (track.artist.isNotEmpty) track.artist,
      if (track.albumName.isNotEmpty) track.albumName,
    ];
    final cover = track.coverUrl ?? '';
    return <String, dynamic>{
      'videoId': 'remote:${_kind?.name ?? 'server'}:${track.id}',
      'remote': true,
      'remoteId': track.id,
      'title': track.title,
      if (track.artist.isNotEmpty) 'artist': track.artist,
      if (track.albumName.isNotEmpty) 'albumName': track.albumName,
      if (track.duration != null && track.duration!.inSeconds > 0)
        'duration_seconds': track.duration!.inSeconds,
      'subtitle': details.isEmpty ? 'Server music' : details.join(' • '),
      if (cover.isNotEmpty)
        'thumbnails': [
          {'url': cover},
        ],
    };
  }

  List<RemoteTrack> _parseSubsonicSongs(
    dynamic songs, {
    String albumId = '',
    String albumName = '',
    String albumCover = '',
  }) {
    if (songs is! List) return const [];
    final tracks = <RemoteTrack>[];
    for (final raw in songs) {
      if (raw is! Map) continue;
      final id = raw['id']?.toString() ?? '';
      final title = (raw['title'] ?? '').toString().trim();
      if (id.isEmpty || title.isEmpty) continue;
      var coverArt = raw['coverArt']?.toString() ?? '';
      if (coverArt.isEmpty) coverArt = albumCover;
      final seconds = int.tryParse('${raw['duration'] ?? ''}') ?? 0;
      tracks.add(
        RemoteTrack(
          id: id,
          title: title,
          artist: raw['artist']?.toString().trim() ?? '',
          albumName: raw['album']?.toString().trim() ?? albumName,
          albumId: (raw['albumId']?.toString() ?? '').isEmpty
              ? albumId
              : raw['albumId'].toString(),
          coverUrl: coverArt.isEmpty
              ? null
              : _subsonicUri(_serverUrl!, 'getCoverArt.view', {
                  ..._subsonicAuthParams(),
                  'id': coverArt,
                  'size': '300',
                }).toString(),
          duration: seconds > 0 ? Duration(seconds: seconds) : null,
        ),
      );
    }
    return tracks;
  }

  List<RemoteArtist> _parseSubsonicArtists(dynamic indexes) {
    final artists = <RemoteArtist>[];
    for (final index in _asList(indexes)) {
      if (index is! Map) continue;
      for (final raw in _asList(index['artist'])) {
        if (raw is! Map) continue;
        final id = raw['id']?.toString() ?? '';
        final name = (raw['name'] ?? '').toString().trim();
        if (id.isEmpty || name.isEmpty) continue;
        artists.add(
          RemoteArtist(
            id: id,
            name: name,
            albumCount: int.tryParse('${raw['albumCount'] ?? 0}') ?? 0,
          ),
        );
      }
    }
    return artists;
  }

  List<RemoteArtist> _parseJellyfinArtists(dynamic list) {
    if (list is! List) return const [];
    final artists = <RemoteArtist>[];
    for (final raw in list) {
      if (raw is! Map) continue;
      final id = raw['Id']?.toString() ?? '';
      final name = (raw['Name'] ?? '').toString().trim();
      if (id.isEmpty || name.isEmpty) continue;
      artists.add(
        RemoteArtist(
          id: id,
          name: name,
          albumCount:
              int.tryParse('${raw['AlbumCount'] ?? raw['ChildCount'] ?? 0}') ??
              0,
          imageUrl: _jellyfinHasImage(raw) ? _jellyfinImageUrl(id) : null,
        ),
      );
    }
    return artists;
  }

  List<RemotePlaylist> _parseSubsonicPlaylists(dynamic list) {
    if (list is! List) return const [];
    final playlists = <RemotePlaylist>[];
    for (final raw in list) {
      if (raw is! Map) continue;
      final id = raw['id']?.toString() ?? '';
      final name = (raw['name'] ?? '').toString().trim();
      if (id.isEmpty || name.isEmpty) continue;
      final coverArt = raw['coverArt']?.toString() ?? '';
      playlists.add(
        RemotePlaylist(
          id: id,
          name: name,
          songCount: int.tryParse('${raw['songCount'] ?? 0}') ?? 0,
          coverUrl: coverArt.isEmpty
              ? null
              : _subsonicUri(_serverUrl!, 'getCoverArt.view', {
                  ..._subsonicAuthParams(),
                  'id': coverArt,
                  'size': '300',
                }).toString(),
        ),
      );
    }
    return playlists;
  }

  List<RemotePlaylist> _parseJellyfinPlaylists(dynamic list) {
    if (list is! List) return const [];
    final playlists = <RemotePlaylist>[];
    for (final raw in list) {
      if (raw is! Map) continue;
      final id = raw['Id']?.toString() ?? '';
      final name = (raw['Name'] ?? '').toString().trim();
      if (id.isEmpty || name.isEmpty) continue;
      playlists.add(
        RemotePlaylist(
          id: id,
          name: name,
          songCount:
              int.tryParse('${raw['ChildCount'] ?? raw['ItemCount'] ?? 0}') ??
              0,
          coverUrl: _jellyfinHasImage(raw) ? _jellyfinImageUrl(id) : null,
        ),
      );
    }
    return playlists;
  }

  List<RemoteAlbum> _parseSubsonicAlbums(dynamic list) {
    if (list is! List) return const [];
    final albums = <RemoteAlbum>[];
    for (final raw in list) {
      if (raw is! Map) continue;
      final id = raw['id']?.toString() ?? '';
      final name = (raw['name'] ?? raw['title'] ?? raw['album'] ?? '')
          .toString()
          .trim();
      if (id.isEmpty || name.isEmpty) continue;
      final coverArt = raw['coverArt']?.toString() ?? '';
      albums.add(
        RemoteAlbum(
          id: id,
          name: name,
          artist: (raw['artist'] ?? '').toString().trim(),
          songCount: int.tryParse('${raw['songCount'] ?? 0}') ?? 0,
          year: int.tryParse('${raw['year'] ?? ''}'),
          coverUrl: coverArt.isEmpty
              ? null
              : _subsonicUri(_serverUrl!, 'getCoverArt.view', {
                  ..._subsonicAuthParams(),
                  'id': coverArt,
                  'size': '300',
                }).toString(),
        ),
      );
    }
    return albums;
  }

  List<RemoteAlbum> _parseJellyfinAlbums(dynamic list) {
    if (list is! List) return const [];
    final albums = <RemoteAlbum>[];
    for (final raw in list) {
      if (raw is! Map) continue;
      final id = raw['Id']?.toString() ?? '';
      final name = (raw['Name'] ?? '').toString().trim();
      if (id.isEmpty || name.isEmpty) continue;
      final artist = (raw['AlbumArtist'] ?? '').toString().trim();
      albums.add(
        RemoteAlbum(
          id: id,
          name: name,
          artist: artist.isNotEmpty ? artist : _joinArtists(raw['Artists']),
          songCount:
              int.tryParse(
                '${raw['ChildCount'] ?? raw['RecursiveItemCount'] ?? 0}',
              ) ??
              0,
          year: int.tryParse('${raw['ProductionYear'] ?? ''}'),
          coverUrl: _jellyfinHasImage(raw) ? _jellyfinImageUrl(id) : null,
        ),
      );
    }
    return albums;
  }

  List<RemoteTrack> _parseJellyfinTracks(dynamic list, String albumId) {
    if (list is! List) return const [];
    final tracks = <RemoteTrack>[];
    for (final raw in list) {
      if (raw is! Map) continue;
      final id = raw['Id']?.toString() ?? '';
      final title = (raw['Name'] ?? '').toString().trim();
      if (id.isEmpty || title.isEmpty) continue;
      final artist = _joinArtists(raw['Artists']);
      final ticks = int.tryParse('${raw['RunTimeTicks'] ?? ''}');
      String? coverUrl;
      if (_jellyfinHasImage(raw)) {
        coverUrl = _jellyfinImageUrl(id);
      } else if (raw['AlbumPrimaryImageTag'] != null) {
        coverUrl = _jellyfinImageUrl((raw['AlbumId'] ?? albumId).toString());
      }
      tracks.add(
        RemoteTrack(
          id: id,
          title: title,
          artist: artist.isNotEmpty
              ? artist
              : (raw['AlbumArtist'] ?? '').toString().trim(),
          albumName: (raw['Album'] ?? '').toString().trim(),
          albumId: (raw['AlbumId'] ?? albumId).toString(),
          coverUrl: coverUrl,
          duration: ticks != null && ticks > 0
              ? Duration(microseconds: ticks ~/ 10)
              : null,
        ),
      );
    }
    return tracks;
  }

  String _jellyfinImageUrl(String id) {
    return Uri.parse(
          '$_serverUrl/Items/${Uri.encodeComponent(id)}/Images/Primary',
        )
        .replace(
          queryParameters: {
            'fillHeight': '300',
            'fillWidth': '300',
            'quality': '90',
            'api_key': _token ?? '',
          },
        )
        .toString();
  }

  String _subsonicBase(String url) =>
      url.toLowerCase().endsWith('/rest') ? url : '$url/rest';

  Uri _subsonicUri(String url, String endpoint, Map<String, String> params) {
    return Uri.parse(
      '${_subsonicBase(url)}/$endpoint',
    ).replace(queryParameters: params);
  }

  Map<String, String> _subsonicAuthParams({bool json = true}) {
    return {
      'u': _username ?? '',
      't': _token ?? '',
      's': _salt ?? '',
      'v': subsonicApiVersion,
      'c': 'MusicJester',
      if (json) 'f': 'json',
    };
  }

  Future<Map<String, dynamic>> _subsonicGet(
    String endpoint,
    Map<String, String> params,
  ) async {
    final uri = _subsonicUri(_serverUrl!, endpoint, {
      ..._subsonicAuthParams(),
      ...params,
    });
    final response = await _request(
      () => _client.get(uri, headers: {'Accept': 'application/json'}),
    );
    if (response.statusCode != 200) {
      throw RemoteMusicException(
        'The server returned an error (${response.statusCode}).',
      );
    }
    final json = _tryDecode(response);
    final body = json is Map ? json['subsonic-response'] : null;
    if (body is! Map) {
      throw const RemoteMusicException('The server sent unreadable data.');
    }
    if (body['status'] != 'ok') {
      final error = body['error'];
      final code = error is Map ? int.tryParse('${error['code']}') : null;
      if (code == 40 || code == 41 || code == 44) {
        throw const RemoteMusicException(
          'Your login is no longer valid. Log out and connect again.',
        );
      }
      final message = error is Map ? error['message']?.toString() : null;
      throw RemoteMusicException(
        message != null && message.isNotEmpty
            ? message
            : 'The server refused the request.',
      );
    }
    return Map<String, dynamic>.from(body);
  }

  Future<Map<String, dynamic>> _jellyfinGet(
    String path,
    Map<String, String> params,
  ) async {
    final query = <String, String>{
      ...params,
      if (_userId != null && _userId!.isNotEmpty) 'userId': _userId!,
    };
    final uri = Uri.parse('$_serverUrl$path').replace(queryParameters: query);
    final response = await _request(
      () => _client.get(
        uri,
        headers: {'X-Emby-Token': _token ?? '', 'Accept': 'application/json'},
      ),
    );
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const RemoteMusicException(
        'Your login is no longer valid. Log out and connect again.',
      );
    }
    if (response.statusCode != 200) {
      throw RemoteMusicException(
        'The server returned an error (${response.statusCode}).',
      );
    }
    final json = _tryDecode(response);
    if (json is! Map) {
      throw const RemoteMusicException('The server sent unreadable data.');
    }
    return Map<String, dynamic>.from(json);
  }

  Future<http.Response> _request(Future<http.Response> Function() send) async {
    try {
      return await send().timeout(timeout);
    } on TimeoutException {
      throw const RemoteMusicException('The server took too long to answer.');
    } catch (_) {
      throw const RemoteMusicException(
        'Could not reach the server. Check the URL and your network.',
      );
    }
  }
}
