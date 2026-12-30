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
    expect(
      library.getPlaylist(key)!['songs'].map((s) => s['title']).toList(),
      ['Apple', 'Zebra'],
    );
    await library.sortPlaylist(key, by: 'artist');
    expect(
      library.getPlaylist(key)!['songs'].map((s) => s['artist']).toList(),
      ['Alpha', 'Zulu'],
    );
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
