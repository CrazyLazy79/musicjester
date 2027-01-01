import 'package:collection/collection.dart';
import 'package:flutter/cupertino.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:yt_music/ytmusic.dart';

import '../utils/song_identity.dart';

class LibraryService extends ChangeNotifier {
  final Box _box;
  late Map _playlists;

  LibraryService._(this._box) {
    _init();
  }

  static Future<LibraryService> create() async {
    final boxName = 'LIBRARY';
    await Hive.openBox(boxName);
    final instance = LibraryService._(Hive.box(boxName));
    await instance._migrateLibIcons();
    return instance;
  }

  void _init() {
    _playlists = _box.toMap();
    _box.listenable().addListener(() {
      _playlists = _box.toMap();
      notifyListeners();
    });
  }

  Map get playlists => _playlists;
  Map get userPlaylists => Map.fromEntries(
    _playlists.entries.where((item) => item.value['isPredefined'] == false),
  );
  Map? getPlaylist(String playlistId) => _box.get(playlistId);

  Future<void> reInit() async {
    await _migrateLibIcons();
    _playlists = _box.toMap();
    notifyListeners();
  }

  Future<void> _migrateLibIcons() async {
    for (final entry in userPlaylists.entries) {
      final id = entry.key;
      final item = entry.value;
      if (!item.keys.contains("iconId")) {
        await _box.put(id, {...item, 'iconId': 'musicNoteList'});
      }
    }
  }

  Future<String> createPlaylist(
    String title,
    String iconId, {
    Map? item,
  }) async {
    if (title.trim().isEmpty) {
      return "Playlist name can't be empty";
    }
    await _box.put(_newPlaylistId(), {
      'title': title,
      'iconId': iconId,
      'isPredefined': false,
      'songs': item != null ? [item] : [],
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    });
    notifyListeners();
    if (item != null) {
      return '${item['title']} added to $title';
    } else {
      return 'Playlist $title created';
    }
  }

  /// Builds a playlist key that is not used yet. Two playlists made in the
  /// same millisecond must not overwrite each other.
  String _newPlaylistId() {
    var stamp = DateTime.now().millisecondsSinceEpoch;
    while (_box.containsKey('CSTMPL$stamp')) {
      stamp++;
    }
    return 'CSTMPL$stamp';
  }

  Future<String> createPlaylistFromSongs(String title, List songs) async {
    final id = _newPlaylistId();
    await _box.put(id, {
      'title': title.trim().isEmpty ? 'Imported Playlist' : title.trim(),
      'iconId': 'musicNoteList',
      'isPredefined': false,
      'songs': List<Map<String, dynamic>>.from(
        songs.map((song) => Map<String, dynamic>.from(song as Map)),
      ),
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    });
    notifyListeners();
    return id;
  }

  static bool _isYouTubeHost(String host) {
    final lower = host.toLowerCase();
    return lower == 'youtube.com' || lower.endsWith('.youtube.com');
  }

  Future<String> importPlaylist(String playlistUrl) async {
    try {
      Uri uri = Uri.parse(playlistUrl);
      String? playlistId = uri.queryParameters['list'];
      final scheme = uri.scheme.toLowerCase();
      if ((scheme != 'http' && scheme != 'https') ||
          !_isYouTubeHost(uri.host) ||
          playlistId == null ||
          playlistId.trim().isEmpty) {
        return 'Invalid Url';
      }
      String id = playlistId;
      if (_playlists[id] != null) {
        return 'Playlist is already added';
      }
      String browseId = playlistId.startsWith("VL")
          ? playlistId
          : "VL$playlistId";
      Map<String, dynamic> playlist = await GetIt.I<YTMusic>().importPlaylist(
        browseId,
      );
      await _box.put(id, {
        ...playlist,
        'iconId': 'musicNoteList',
        'isPredefined': true,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });
      notifyListeners();
      return 'Added to Library';
    } catch (e) {
      return "Error importing playlist";
    }
  }

  Future<String> addToOrRemoveFromLibrary(Map item) async {
    String id = item['playlistId'];
    if (_playlists[id] != null) {
      await _box.delete(id);
      notifyListeners();
      return 'Removed from Library';
    } else {
      await _box.put(id, {
        ...item,
        'isPredefined': true,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });
      notifyListeners();
      return 'Added to Library';
    }
  }

  Future<String> editPlaylist({
    String? title,
    required String playlistId,
    required String iconId,
  }) async {
    if (_playlists[playlistId] == null) {
      return 'Playlist does not exist';
    }
    if (title == null || title.trim().isEmpty) {
      return "Playlist name can't be empty";
    }
    Map playlist = await _box.get(playlistId);
    playlist['title'] = title;
    playlist['iconId'] = iconId;
    await _box.put(playlistId, playlist);
    notifyListeners();
    return 'Playlist updated';
  }

  Future<String> removeFromLibrary(String key) async {
    if (_playlists.containsKey(key)) {
      await _box.delete(key);
      notifyListeners();
      return 'Removed from Library';
    } else {
      return 'Does not exist in Library';
    }
  }

  static bool _sameSong(Map song, Map item) {
    final left = songIdentity(song);
    final right = songIdentity(item);
    if (left != null && right != null) return left == right;
    if (left != null || right != null) return false;
    return const DeepCollectionEquality().equals(song, item);
  }

  Future<String> addToPlaylist({required Map item, required String key}) async {
    Map? playlist = await _box.get(key);
    if (playlist == null) return 'Playlist does not exist';
    List songs = playlist['songs'] ?? [];
    if (songs.any((song) => song is Map && _sameSong(song, item))) {
      return 'Already present in Playlist';
    }
    songs.add(item);
    playlist['songs'] = songs;
    await _box.put(key, playlist);
    notifyListeners();
    return 'Added to Playlist';
  }

  Future<String> removeFromPlaylist({
    required Map item,
    required String playlistId,
  }) async {
    Map? playlist = await _box.get(playlistId);
    if (playlist == null) return 'Playlist does not exist';
    List songs = playlist['songs'] ?? [];
    final index = songs.indexWhere(
      (song) => song is Map && _sameSong(song, item),
    );
    if (index >= 0) {
      songs.removeAt(index);
      playlist['songs'] = songs;
      await _box.put(playlistId, playlist);
      notifyListeners();
      return 'Removed from Playlist';
    } else {
      return 'An error occured';
    }
  }

  Future<String> duplicatePlaylist(String playlistId) async {
    Map? playlist = await _box.get(playlistId);
    if (playlist == null) return 'Playlist does not exist';
    await _box.put(_newPlaylistId(), {
      'title': '${playlist['title']} (Copy)',
      'iconId': playlist['iconId'] ?? 'musicNoteList',
      'isPredefined': false,
      'songs': List.from(playlist['songs'] ?? []),
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    });
    notifyListeners();
    return 'Playlist duplicated';
  }

  static String _artistSortValue(Object? song) {
    if (song is! Map) return '';
    for (final key in const ['artist', 'artistName']) {
      final value = song[key];
      if (value is String && value.trim().isNotEmpty) return value;
    }
    final artists = song['artists'];
    if (artists is List) {
      for (final artist in artists) {
        final name = artist is Map ? artist['name'] : artist;
        if (name is String && name.trim().isNotEmpty) return name;
      }
    } else if (artists is String && artists.trim().isNotEmpty) {
      return artists;
    }
    return '';
  }

  Future<String> sortPlaylist(String playlistId, {String by = 'title'}) async {
    Map? playlist = await _box.get(playlistId);
    if (playlist == null) return 'Playlist does not exist';
    final songs = List.from(playlist['songs'] ?? []);
    songs.sort((a, b) {
      final String left;
      final String right;
      if (by == 'artist') {
        left = _artistSortValue(a);
        right = _artistSortValue(b);
      } else {
        left = (a is Map ? a['title'] ?? '' : '').toString();
        right = (b is Map ? b['title'] ?? '' : '').toString();
      }
      return left.toLowerCase().compareTo(right.toLowerCase());
    });
    playlist['songs'] = songs;
    await _box.put(playlistId, playlist);
    notifyListeners();
    return by == 'artist' ? 'Sorted by artist' : 'Sorted A to Z';
  }

  Future<String> clearPlaylist(String playlistId) async {
    Map? playlist = await _box.get(playlistId);
    if (playlist == null) return 'Playlist does not exist';
    playlist['songs'] = [];
    await _box.put(playlistId, playlist);
    notifyListeners();
    return 'Playlist cleared';
  }

  /// Adds or changes the given playlists and keeps all other playlists.
  Future setPlaylists(Map value) async {
    await Future.forEach(value.entries, (entry) async {
      await _box.put(entry.key, entry.value);
    });
    _playlists = _box.toMap();
    notifyListeners();
  }

  /// Changes one playlist and keeps all other playlists.
  Future updatePlaylist(String playlistId, Map playlist) =>
      setPlaylists({playlistId: playlist});

  /// Replaces all playlists with [value]. Used when restoring a backup.
  Future replacePlaylists(Map value) async {
    await _box.clear();
    await setPlaylists(value);
  }
}
