import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/android_auto_browse.dart';

void main() {
  final favourites = [
    {
      'videoId': 'fav1',
      'title': 'Favourite One',
      'artists': [
        {'name': 'Artist A'},
        {'name': 'Artist B'},
      ],
      'thumbnails': [
        {'url': 'https://example.com/fav1.jpg'},
      ],
    },
    {'videoId': 'fav2', 'title': 'Favourite Two', 'artist': 'Artist C'},
  ];
  final downloads = [
    {'videoId': 'dl1', 'title': 'Downloaded One', 'subtitle': 'Artist D'},
  ];
  final playlists = <String, Map>{
    'CSTMPL1': {
      'title': 'Road Trip',
      'songs': [
        {'videoId': 'p1', 'title': 'Road Song', 'album': {'name': 'Open Road'}},
      ],
    },
  };

  List children(String id) => AndroidAutoBrowse().children(
    parentMediaId: id,
    rootId: 'root',
    favourites: favourites,
    downloads: downloads,
    playlists: playlists,
  );

  test('root shows the three library folders', () {
    final root = children('root');
    expect(root.map((item) => item.title), [
      'Favourites',
      'Playlists',
      'Downloads',
    ]);
    expect(root.every((item) => item.playable == false), isTrue);
  });

  test('favourites are playable and keep their order', () {
    final browse = AndroidAutoBrowse();
    final items = browse.children(
      parentMediaId: AndroidAutoBrowse.favouritesId,
      rootId: 'root',
      favourites: favourites,
      downloads: downloads,
      playlists: playlists,
    );
    expect(items.map((item) => item.title), [
      'Favourite One',
      'Favourite Two',
    ]);
    expect(items.first.artist, 'Artist A, Artist B');
    expect(items.first.artUri.toString(), 'https://example.com/fav1.jpg');
    expect(items.last.artist, 'Artist C');
    final target = browse.targetFor(items.last.id);
    expect(target, isNotNull);
    expect(target!.index, 1);
    expect(target.songs, hasLength(2));
  });

  test('drops plain http artwork from public hosts', () {
    final browse = AndroidAutoBrowse();
    final items = browse.children(
      parentMediaId: AndroidAutoBrowse.favouritesId,
      rootId: 'root',
      favourites: [
        {
          'videoId': 'fav3',
          'title': 'Plain Art',
          'thumbnails': [
            {'url': 'http://example.com/fav3.jpg'},
          ],
        },
        {
          'videoId': 'fav4',
          'title': 'LAN Art',
          'thumbnails': [
            {'url': 'http://192.168.1.5/fav4.jpg'},
          ],
        },
      ],
      downloads: downloads,
      playlists: playlists,
    );
    expect(items[0].artUri, isNull);
    expect(items[1].artUri.toString(), 'http://192.168.1.5/fav4.jpg');
  });

  test('playlists list their songs and keep the playlist in the target', () {
    final browse = AndroidAutoBrowse();
    final folders = browse.children(
      parentMediaId: AndroidAutoBrowse.playlistsId,
      rootId: 'root',
      favourites: favourites,
      downloads: downloads,
      playlists: playlists,
    );
    expect(folders, hasLength(1));
    expect(folders.first.title, 'Road Trip');
    expect(folders.first.playable, false);

    final songs = browse.children(
      parentMediaId: folders.first.id,
      rootId: 'root',
      favourites: favourites,
      downloads: downloads,
      playlists: playlists,
    );
    expect(songs.single.title, 'Road Song');
    expect(songs.single.album, 'Open Road');
    final target = browse.targetFor(songs.single.id);
    expect(target!.songs.single['videoId'], 'p1');
    expect(target.index, 0);
  });

  test('downloads and unknown folders', () {
    final downloadsItems = children(AndroidAutoBrowse.downloadsId);
    expect(downloadsItems.single.title, 'Downloaded One');
    expect(downloadsItems.single.artist, 'Artist D');
    expect(children('missing'), isEmpty);
  });

  group('offline download search', () {
    final songs = [
      {
        'videoId': 'a',
        'title': 'Midnight Road',
        'artists': [
          {'name': 'Artist Z'},
        ],
      },
      {'videoId': 'b', 'title': 'Artist Z', 'artist': 'Other'},
      {'videoId': 'c', 'title': 'Morning Light', 'artist': 'Artist Z'},
    ];

    test('matches title and artist without case sensitivity', () {
      final browse = AndroidAutoBrowse();
      expect(
        browse.searchSongs(songs, 'midnight').map((s) => s['videoId']),
        ['a'],
      );
      expect(
        browse.searchSongs(songs, 'ARTIST z').map((s) => s['videoId']),
        ['b', 'a', 'c'],
      );
    });

    test('needs all query words and ignores empty queries', () {
      final browse = AndroidAutoBrowse();
      expect(browse.searchSongs(songs, 'road midnight'), hasLength(1));
      expect(browse.searchSongs(songs, 'road missing'), isEmpty);
      expect(browse.searchSongs(songs, '   '), isEmpty);
    });

    test('puts title matches first and respects the limit', () {
      final browse = AndroidAutoBrowse();
      final results = browse.searchSongs(songs, 'artist z', limit: 2);
      expect(results.map((s) => s['videoId']), ['b', 'a']);
    });
  });
}
