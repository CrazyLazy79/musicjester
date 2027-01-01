import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/local_music_service.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Directory musicDir;
  late Directory artDir;
  late List<String> tagReads;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-local-test');
    musicDir = Directory('${tempDir.path}/Music');
    await musicDir.create(recursive: true);
    artDir = Directory('${tempDir.path}/art');
    tagReads = [];
    Hive.init('${tempDir.path}/hive');
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  Future<File> writeFile(String relative, String content) async {
    final file = File('${musicDir.path}/$relative');
    await file.parent.create(recursive: true);
    await file.writeAsString(content);
    return file;
  }

  Future<LocalMusicService> createService({
    Map<String, LocalTrackInfo?> tags = const {},
    Set<String> failing = const {},
    Duration watchDebounce = const Duration(seconds: 2),
    Future<void> Function(String path)? gate,
  }) {
    return LocalMusicService.create(
      artDirectory: artDir,
      watchDebounce: watchDebounce,
      tagReader: (path) async {
        final name = path.split(Platform.pathSeparator).last;
        tagReads.add(name);
        if (gate != null) await gate(path);
        if (failing.contains(name)) throw Exception('bad tags');
        return tags[name];
      },
    );
  }

  Future<void> waitForSongs(LocalMusicService service, int count) async {
    final end = DateTime.now().add(const Duration(seconds: 5));
    while (DateTime.now().isBefore(end)) {
      if (service.songs.length == count) return;
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    fail(
      'Songs did not refresh in time: ${service.songs.map((s) => s['title'])}',
    );
  }

  Map<String, dynamic> songByTitle(
    List<Map<String, dynamic>> songs,
    String title,
  ) {
    return songs.firstWhere((song) => song['title'] == title);
  }

  test('scans audio files, reads tags and keeps cover art', () async {
    final cover = Uint8List.fromList([1, 2, 3, 4]);
    final first = await writeFile('01 First.mp3', 'one');
    await writeFile('sub/02 Second.flac', 'two');
    await writeFile('notes.txt', 'not music');
    await writeFile('cover.jpg', 'not music');
    await writeFile('.hidden/secret.mp3', 'hidden');
    await writeFile('.partials/part.mp3', 'partial');
    await writeFile('03 Third.M4A', 'three');
    await writeFile('sub/deep/04 Fourth.ogg', 'four');

    final service = await createService(
      tags: {
        '01 First.mp3': LocalTrackInfo(
          title: 'First Light',
          artist: 'The Lights',
          album: 'Dawn',
          picture: cover,
          durationSeconds: 205,
        ),
        '02 Second.flac': const LocalTrackInfo(artist: 'Solo'),
        '03 Third.M4A': null,
      },
      failing: {'04 Fourth.ogg'},
    );

    final count = await service.scanFolder(musicDir.path);
    expect(count, 4);
    expect(service.folderPath, musicDir.path);

    final songs = service.songs;
    expect(songs.map((song) => song['title']), [
      '02 Second',
      '03 Third',
      '04 Fourth',
      'First Light',
    ]);

    final firstSong = songByTitle(songs, 'First Light');
    expect(firstSong['local'], true);
    expect(firstSong['filePath'], first.path);
    expect(firstSong['artist'], 'The Lights');
    expect(firstSong['albumName'], 'Dawn');
    expect(firstSong['subtitle'], 'The Lights • Dawn');
    expect(firstSong['duration_seconds'], 205);
    expect(firstSong['videoId'], startsWith('local:'));
    final artPath = firstSong['localArtPath'] as String;
    expect(File(artPath).existsSync(), true);
    expect(await File(artPath).readAsBytes(), cover);

    final secondSong = songByTitle(songs, '02 Second');
    expect(secondSong['filePath'], endsWith('02 Second.flac'));
    expect(secondSong['subtitle'], 'Solo');
    expect(secondSong.containsKey('duration_seconds'), false);
    expect(secondSong.containsKey('localArtPath'), false);

    final thirdSong = songByTitle(songs, '03 Third');
    expect(thirdSong['filePath'], endsWith('03 Third.M4A'));
    expect(thirdSong['subtitle'], 'Unknown artist');

    final fourthSong = songByTitle(songs, '04 Fourth');
    expect(fourthSong['filePath'], endsWith('04 Fourth.ogg'));

    expect(
      songs.map((song) => song['videoId']).toSet().length,
      songs.length,
      reason: 'every song needs its own id',
    );
    expect(tagReads.contains('notes.txt'), false);
    expect(tagReads.contains('secret.mp3'), false);
    expect(tagReads.contains('part.mp3'), false);
  });

  test('restores the scanned songs after a restart', () async {
    await writeFile('song.mp3', 'one');
    final service = await createService(
      tags: {
        'song.mp3': const LocalTrackInfo(title: 'Saved Song', artist: 'Me'),
      },
    );
    await service.scanFolder(musicDir.path);

    await Hive.close();
    Hive.init('${tempDir.path}/hive');
    tagReads.clear();
    final restored = await createService();

    expect(restored.folderPath, musicDir.path);
    expect(restored.songs.length, 1);
    expect(restored.songs.single['title'], 'Saved Song');
    expect(restored.songs.single['subtitle'], 'Me');
    expect(tagReads, isEmpty, reason: 'restoring must not scan again');
  });

  test('search index reflects scans and a cleared folder', () async {
    await writeFile('a.mp3', 'one');
    final tags = <String, LocalTrackInfo?>{
      'a.mp3': const LocalTrackInfo(title: 'Old Song'),
    };
    final service = await createService(tags: tags);
    addTearDown(service.dispose);
    await service.scanFolder(musicDir.path);
    expect(service.searchSongs('old').map((song) => song['title']), [
      'Old Song',
    ]);
    expect(service.searchSongs('old'), hasLength(1));

    await service.clearFolder();
    expect(service.searchSongs('old'), isEmpty);

    await File('${musicDir.path}/a.mp3').delete();
    await writeFile('b.mp3', 'two');
    tags['b.mp3'] = const LocalTrackInfo(title: 'New Song');
    await service.scanFolder(musicDir.path);
    expect(service.searchSongs('new').map((song) => song['title']), [
      'New Song',
    ]);
    expect(service.searchSongs('old'), isEmpty);
  });

  test('scanning again refreshes the song list', () async {
    final first = await writeFile('a.mp3', 'one');
    await writeFile('b.mp3', 'two');
    final service = await createService();
    expect(await service.scanFolder(musicDir.path), 2);

    await first.delete();
    expect(await service.scanFolder(musicDir.path), 1);
    expect(service.songs.single['title'], 'b');
  });

  test('reuses saved song data for unchanged files', () async {
    await writeFile('a.mp3', 'one');
    final service = await createService(
      tags: {'a.mp3': const LocalTrackInfo(title: 'First Song')},
    );
    expect(await service.scanFolder(musicDir.path), 1);
    expect(tagReads, ['a.mp3']);
    tagReads.clear();

    expect(await service.scanFolder(musicDir.path), 1);

    expect(tagReads, isEmpty);
    expect(service.songs.single['title'], 'First Song');
  });

  test('reads tags for new and changed files', () async {
    final first = await writeFile('a.mp3', 'one');
    await writeFile('b.mp3', 'two');
    final tags = <String, LocalTrackInfo?>{
      'a.mp3': const LocalTrackInfo(title: 'Old A'),
      'b.mp3': const LocalTrackInfo(title: 'B'),
    };
    final service = await createService(tags: tags);
    expect(await service.scanFolder(musicDir.path), 2);
    tagReads.clear();

    await first.writeAsString('one changed with more bytes');
    tags['a.mp3'] = const LocalTrackInfo(
      title: 'New A',
      artist: 'New Artist',
      album: 'New Album',
    );
    await writeFile('c.mp3', 'three');
    tags['c.mp3'] = const LocalTrackInfo(title: 'C');

    expect(await service.scanFolder(musicDir.path), 3);
    expect(tagReads.toSet(), {'a.mp3', 'c.mp3'});
    expect(
      songByTitle(service.songs, 'New A')['subtitle'],
      'New Artist • New Album',
    );
    expect(songByTitle(service.songs, 'B')['title'], 'B');
    expect(songByTitle(service.songs, 'C')['title'], 'C');
  });

  test(
    'restores a recently missing file from cache without reading tags',
    () async {
      final file = await writeFile('gone.mp3', 'one');
      final savedStat = await file.stat();
      final service = await createService(
        tags: {
          'gone.mp3': LocalTrackInfo(
            title: 'Cached Song',
            picture: Uint8List.fromList([5, 5, 5]),
          ),
        },
      );
      await service.scanFolder(musicDir.path);
      final artPath = service.songs.single['localArtPath'] as String;
      expect(File(artPath).existsSync(), true);
      tagReads.clear();

      await file.delete();
      expect(await service.scanFolder(musicDir.path), 0);
      expect(service.songs, isEmpty);
      expect(service.missingSongs.single['title'], 'Cached Song');
      expect(File(artPath).existsSync(), true);

      // Another scan while the file is still missing keeps the cached song
      // and its cover art.
      expect(await service.scanFolder(musicDir.path), 0);
      expect(service.missingSongs.single['title'], 'Cached Song');
      expect(File(artPath).existsSync(), true);

      final restored = await writeFile('gone.mp3', 'one');
      await restored.setLastModified(savedStat.modified);
      expect(await service.scanFolder(musicDir.path), 1);

      expect(tagReads, isEmpty);
      expect(service.songs.single['title'], 'Cached Song');
      expect(service.missingSongs, isEmpty);
      expect(File(artPath).existsSync(), true);
    },
  );

  test('refreshFolder keeps old songs when the folder is missing', () async {
    await writeFile('a.mp3', 'one');
    final service = await createService(
      tags: {'a.mp3': const LocalTrackInfo(title: 'Still Here')},
    );
    await service.scanFolder(musicDir.path);

    await musicDir.delete(recursive: true);
    expect(await service.refreshFolder(), 1);

    expect(service.folderPath, musicDir.path);
    expect(service.songs.single['title'], 'Still Here');
  });

  test('clears the folder, its songs and its cover images', () async {
    await writeFile('song.mp3', 'one');
    final service = await createService(
      tags: {
        'song.mp3': LocalTrackInfo(
          title: 'With Art',
          picture: Uint8List.fromList([9, 9, 9]),
        ),
      },
    );
    await service.scanFolder(musicDir.path);
    expect(service.songs.length, 1);
    final artPath = service.songs.single['localArtPath'] as String;
    expect(File(artPath).existsSync(), true);
    await artDir.create(recursive: true);
    await File('${artDir.path}/notes.txt').writeAsString('keep me');

    await service.clearFolder();
    expect(service.folderPath, isNull);
    expect(service.songs, isEmpty);
    expect(File(artPath).existsSync(), false);
    expect(File('${artDir.path}/notes.txt').existsSync(), true);
  });

  test('deletes cover images that no longer belong to a song', () async {
    final removed = await writeFile('removed.mp3', 'one');
    final untagged = await writeFile('untagged.mp3', 'two');
    await writeFile('kept.mp3', 'three');
    final tags = <String, LocalTrackInfo?>{
      'removed.mp3': LocalTrackInfo(
        title: 'Removed Art',
        picture: Uint8List.fromList([1, 1, 1]),
      ),
      'untagged.mp3': LocalTrackInfo(
        title: 'Lost Art',
        picture: Uint8List.fromList([2, 2, 2]),
      ),
      'kept.mp3': LocalTrackInfo(
        title: 'Kept Art',
        picture: Uint8List.fromList([3, 3, 3]),
      ),
    };
    final service = await createService(tags: tags);
    await service.scanFolder(musicDir.path);
    expect(service.songs.length, 3);
    final removedArt = songByTitle(
      service.songs,
      'Removed Art',
    )['localArtPath'];
    final lostArt = songByTitle(service.songs, 'Lost Art')['localArtPath'];
    final keptArt = songByTitle(service.songs, 'Kept Art')['localArtPath'];
    for (final path in [removedArt, lostArt, keptArt]) {
      expect(File(path as String).existsSync(), true);
    }
    await File('${artDir.path}/notes.txt').writeAsString('keep me');

    await removed.delete();
    // A real file change updates the modified time and size.
    await untagged.writeAsString('two without cover art');
    tags['untagged.mp3'] = const LocalTrackInfo(title: 'Lost Art');
    expect(await service.scanFolder(musicDir.path), 2);

    expect(File(removedArt as String).existsSync(), true);
    expect(
      service.missingSongs.any((song) => song['title'] == 'Removed Art'),
      true,
    );
    expect(File(lostArt as String).existsSync(), false);
    expect(File(keptArt as String).existsSync(), true);
    expect(File('${artDir.path}/notes.txt').existsSync(), true);
    expect(
      songByTitle(service.songs, 'Lost Art').containsKey('localArtPath'),
      false,
    );

    await service.removeMissingSongs([removed.path]);
    expect(service.missingSongs, isEmpty);
    expect(File(removedArt).existsSync(), false);
  });

  test('filters songs by title, artist or album', () {
    final songs = <Map<String, dynamic>>[
      {'title': 'Blue Moon', 'artist': 'The Tests', 'albumName': 'Night'},
      {'title': 'Red River', 'artist': 'Other Band', 'albumName': 'Day'},
      {'title': 'Green', 'artist': 'Blue Singer', 'albumName': 'Colors'},
    ];
    expect(LocalMusicService.filterSongs(songs, ' blue ').length, 2);
    expect(
      LocalMusicService.filterSongs(songs, 'river').single['title'],
      'Red River',
    );
    expect(
      LocalMusicService.filterSongs(songs, 'day').single['title'],
      'Red River',
    );
    expect(LocalMusicService.filterSongs(songs, 'zzz'), isEmpty);
    expect(LocalMusicService.filterSongs(songs, '   ').length, 3);
    expect(LocalMusicService.filterSongs(const [], 'blue'), isEmpty);
  });

  test('startAutoRefresh rescans the saved folder on app start', () async {
    await writeFile('first.mp3', 'one');
    final service = await createService();
    await service.scanFolder(musicDir.path);
    await writeFile('second.mp3', 'two');

    await Hive.close();
    Hive.init('${tempDir.path}/hive');
    final restored = await createService();
    addTearDown(restored.dispose);
    await restored.startAutoRefresh();

    expect(restored.songs.map((song) => song['title']).toSet(), {
      'first',
      'second',
    });
  });

  test('watches the folder and refreshes when files change', () async {
    await writeFile('first.mp3', 'one');
    final service = await createService(
      watchDebounce: const Duration(milliseconds: 50),
    );
    addTearDown(service.dispose);
    await service.scanFolder(musicDir.path);
    await service.startAutoRefresh();
    expect(service.songs.length, 1);

    await writeFile('second.mp3', 'two');
    await waitForSongs(service, 2);
    expect(service.songs.map((song) => song['title']), contains('second'));

    await File('${musicDir.path}/first.mp3').delete();
    await waitForSongs(service, 1);
    expect(service.songs.single['title'], 'second');
  });

  test('dispose stops the watcher and ignores later events', () async {
    await writeFile('first.mp3', 'one');
    final service = await createService(
      watchDebounce: const Duration(milliseconds: 20),
    );
    await service.scanFolder(musicDir.path);
    await service.startAutoRefresh();
    service.dispose();
    service.dispose();

    await writeFile('second.mp3', 'two');
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(service.songs, isEmpty);
    expect(await service.refreshFolder(), 0);

    await Hive.close();
    expect(service.songs, isEmpty);
    expect(service.folderPath, isNull);
  });

  test('rejects a folder that does not exist', () async {
    final service = await createService();
    await expectLater(
      service.scanFolder('${tempDir.path}/not-there'),
      throwsA(isA<LocalMusicException>()),
    );
    expect(service.folderPath, isNull);
    expect(service.songs, isEmpty);
  });

  test('queues a folder chosen during a scan and keeps the latest', () async {
    final folderA = Directory('${tempDir.path}/Folder A');
    final folderB = Directory('${tempDir.path}/Folder B');
    await folderA.create(recursive: true);
    await folderB.create(recursive: true);
    await File('${folderA.path}/a.mp3').writeAsString('a');
    await File('${folderB.path}/b.mp3').writeAsString('b');

    final started = Completer<void>();
    final gate = Completer<void>();
    final service = await createService(
      gate: (path) async {
        if (path.endsWith('a.mp3')) {
          started.complete();
          await gate.future;
        }
      },
    );
    addTearDown(service.dispose);

    final scanA = service.scanFolder(folderA.path);
    await started.future;
    final scanB = service.scanFolder(folderB.path);

    gate.complete();
    expect(await scanA, 1);
    expect(await scanB, 1);
    expect(service.folderPath, folderB.path);
    expect(service.songs.single['title'], 'b');
  });

  test('clearFolder stops an in-flight scan from writing old data', () async {
    await writeFile('old.mp3', 'old');
    final started = Completer<void>();
    final gate = Completer<void>();
    final service = await createService(
      gate: (path) async {
        if (!started.isCompleted) {
          started.complete();
          await gate.future;
        }
      },
    );
    addTearDown(service.dispose);

    final scan = service.scanFolder(musicDir.path);
    await started.future;
    await service.clearFolder();
    gate.complete();
    await scan;

    expect(service.folderPath, isNull);
    expect(service.songs, isEmpty);
  });

  test('queued scan still runs when the first scan fails', () async {
    final folderA = Directory('${tempDir.path}/Fail A');
    final folderB = Directory('${tempDir.path}/Good B');
    await folderA.create();
    await folderB.create();
    final service = await createService();
    addTearDown(service.dispose);
    final started = Completer<void>();
    final gate = Completer<void>();
    final seen = <String>[];
    service.debugScanFolderOnce = (folder) async {
      seen.add(folder);
      if (folder == folderA.path) {
        started.complete();
        await gate.future;
        throw Exception('scan failed');
      }
      return 7;
    };

    final scanA = service.scanFolder(folderA.path);
    await started.future;
    final scanB = service.scanFolder(folderB.path);
    gate.complete();

    await expectLater(scanA, throwsA(isA<Exception>()));
    expect(await scanB, 7);
    expect(seen, [folderA.path, folderB.path]);
  });
}
