import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/library.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;
  late LibraryService library;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-library-test');
    Hive.init(tempDir.path);
    library = await LibraryService.create();
  });

  tearDown(() async {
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
}
