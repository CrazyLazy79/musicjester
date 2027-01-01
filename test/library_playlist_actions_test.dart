import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/library.dart';
import 'package:hive/hive.dart';
import 'package:yt_music/yt_music.dart';

class _FakeYTMusic extends YTMusic {
  _FakeYTMusic()
    : super(
        config: YTConfig(
          visitorData: 'v',
          language: 'en',
          location: 'IN',
          apiKey: 'k',
          clientName: 'WEB_REMIX',
          clientVersion: '1',
        ),
      );

  int importCalls = 0;

  @override
  Future<Map<String, dynamic>> importPlaylist(String browseId) async {
    importCalls++;
    return {
      'title': 'Imported',
      'songs': [
        {'videoId': 'imported-1', 'title': 'Imported song'},
      ],
    };
  }
}

void main() {
  late Directory tempDir;
  late LibraryService library;

  setUp(() async {
    await GetIt.I.reset();
    tempDir = await Directory.systemTemp.createTemp('mj-library-test');
    Hive.init(tempDir.path);
    library = await LibraryService.create();
  });

  tearDown(() async {
    await GetIt.I.reset();
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  Map<String, dynamic> song(String title, String artist) => {
    'videoId': 'id-$title',
    'title': title,
    'artist': artist,
  };

  Future<String> addPlaylist() async {
    await library.createPlaylist(
      'Mix',
      'musicNoteList',
      item: song('Zebra', 'Alpha'),
    );
    final key = library.userPlaylists.keys.single as String;
    await library.addToPlaylist(item: song('Apple', 'Zulu'), key: key);
    return key;
  }

  test('sort playlist by title and artist', () async {
    final key = await addPlaylist();
    await library.sortPlaylist(key);
    expect(library.getPlaylist(key)!['songs'].map((s) => s['title']).toList(), [
      'Apple',
      'Zebra',
    ]);
    await library.sortPlaylist(key, by: 'artist');
    expect(
      library.getPlaylist(key)!['songs'].map((s) => s['artist']).toList(),
      ['Alpha', 'Zulu'],
    );
  });

  test('sort playlist by artist handles empty and non-list artists', () async {
    await library.createPlaylist(
      'Mix',
      'musicNoteList',
      item: {
        'videoId': 'a',
        'title': 'Middle',
        'artists': [
          {'name': 'Beta'},
        ],
      },
    );
    final key = library.userPlaylists.keys.single as String;
    await library.addToPlaylist(
      item: {'videoId': 'b', 'title': 'First Empty', 'artists': const []},
      key: key,
    );
    await library.addToPlaylist(
      item: {'videoId': 'c', 'title': 'Last String', 'artists': 'Zeta'},
      key: key,
    );
    await library.addToPlaylist(
      item: {'videoId': 'd', 'title': 'Named', 'artist': 'Alpha'},
      key: key,
    );

    await library.sortPlaylist(key, by: 'artist');

    expect(
      library.getPlaylist(key)!['songs'].map((song) => song['title']).toList(),
      ['First Empty', 'Named', 'Middle', 'Last String'],
    );
  });

  test('updating one playlist keeps the other playlists', () async {
    await library.createPlaylist(
      'First',
      'musicNoteList',
      item: song('A', 'B'),
    );
    await library.createPlaylist('Second', 'musicNoteList');
    final ids = library.userPlaylists.keys.cast<String>().toList();
    final first = Map<String, dynamic>.from(library.getPlaylist(ids[0])!);
    final second = Map<String, dynamic>.from(library.getPlaylist(ids[1])!);

    first['songs'] = [];
    await library.updatePlaylist(ids[0], first);

    expect(library.getPlaylist(ids[0])!['songs'], isEmpty);
    expect(library.getPlaylist(ids[1]), second);
    expect(library.userPlaylists.length, 2);
  });

  test('replacePlaylists removes old playlists', () async {
    await library.createPlaylist('Old', 'musicNoteList');
    final oldIds = library.userPlaylists.keys.cast<String>().toList();

    await library.replacePlaylists({
      'CSTMPLnew': {'title': 'New', 'isPredefined': false, 'songs': []},
    });

    expect(library.getPlaylist(oldIds.single), isNull);
    expect(library.playlists.keys, ['CSTMPLnew']);
  });

  test('duplicate and clear playlist', () async {
    final key = await addPlaylist();
    await library.duplicatePlaylist(key);
    expect(library.userPlaylists.length, 2);
    final copy = library.userPlaylists.values.firstWhere(
      (playlist) => playlist['title'] == 'Mix (Copy)',
    );
    expect(copy['songs'].length, 2);

    await library.clearPlaylist(key);
    expect(library.getPlaylist(key)!['songs'], isEmpty);
    expect(copy['songs'].length, 2);
  });

  test('importing an existing playlist keeps the saved playlist', () async {
    final ytmusic = _FakeYTMusic();
    GetIt.I.registerSingleton<YTMusic>(ytmusic);
    await library.setPlaylists({
      'PL123': {
        'title': 'Saved playlist',
        'isPredefined': true,
        'songs': [song('Saved Song', 'Artist')],
      },
    });

    final message = await library.importPlaylist(
      'https://www.youtube.com/playlist?list=PL123',
    );

    expect(message, 'Playlist is already added');
    expect(library.getPlaylist('PL123'), isNotNull);
    expect(library.getPlaylist('PL123')!['title'], 'Saved playlist');
    expect(library.getPlaylist('PL123')!['songs'], hasLength(1));
    expect(ytmusic.importCalls, 0);
  });

  test('import accepts only real YouTube hosts over http or https', () async {
    final ytmusic = _FakeYTMusic();
    GetIt.I.registerSingleton<YTMusic>(ytmusic);

    for (final url in [
      'https://notyoutube.com/playlist?list=PL1',
      'https://youtube.com.evil.com/playlist?list=PL1',
      'ftp://www.youtube.com/playlist?list=PL1',
    ]) {
      expect(await library.importPlaylist(url), 'Invalid Url', reason: url);
    }
    expect(ytmusic.importCalls, 0);

    expect(
      await library.importPlaylist(
        'https://music.youtube.com/playlist?list=PL999',
      ),
      'Added to Library',
    );
    expect(ytmusic.importCalls, 1);
  });

  test('playlist songs match by stable identity, not Map identity', () async {
    final key = await addPlaylist();
    final sameApple = Map<String, dynamic>.from(song('Apple', 'Zulu'));

    final duplicate = await library.addToPlaylist(item: sameApple, key: key);
    expect(duplicate, 'Already present in Playlist');
    expect(library.getPlaylist(key)!['songs'], hasLength(2));

    final removed = await library.removeFromPlaylist(
      item: Map<String, dynamic>.from(song('Apple', 'Zulu')),
      playlistId: key,
    );
    expect(removed, 'Removed from Playlist');
    expect(library.getPlaylist(key)!['songs'].map((s) => s['title']), [
      'Zebra',
    ]);
  });

  test(
    'playlist songs without a video ID match by path or remote ID',
    () async {
      await library.createPlaylist(
        'Other sources',
        'musicNoteList',
        item: {'title': 'Local track', 'filePath': '/music/local.mp3'},
      );
      final key = library.userPlaylists.keys.single as String;
      expect(
        await library.addToPlaylist(
          item: {'title': 'Local track', 'filePath': '/music/local.mp3'},
          key: key,
        ),
        'Already present in Playlist',
      );
      await library.addToPlaylist(
        item: {'title': 'Remote track', 'remoteId': 'remote-1'},
        key: key,
      );
      expect(
        await library.removeFromPlaylist(
          item: {'title': 'Remote track', 'remoteId': 'remote-1'},
          playlistId: key,
        ),
        'Removed from Playlist',
      );
    },
  );
}
