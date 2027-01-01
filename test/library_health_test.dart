import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/library_health_service.dart';

void main() {
  Map<String, dynamic> localSong(
    String id,
    String title,
    String path, {
    String artist = 'Artist',
  }) {
    return {
      'videoId': 'local:$id',
      'local': true,
      'title': title,
      'filePath': path,
      'artist': artist,
    };
  }

  Map<String, dynamic> downloadSong(
    String id,
    String title,
    String path, {
    String status = 'DOWNLOADED',
    String artist = 'Artist',
  }) {
    return {
      'videoId': id,
      'title': title,
      'path': path,
      'status': status,
      'artist': artist,
    };
  }

  test('finds missing local files, broken downloads and missing playlist '
      'songs', () async {
    final present = {'/music/ok.mp3', '/music/downloaded.m4a'};
    final service = LibraryHealthService(
      localSongs: [
        localSong('1', 'Good Song', '/music/ok.mp3'),
        localSong('2', 'Gone Song', '/music/gone.mp3'),
      ],
      downloads: [
        downloadSong('yt-ok', 'Saved Song', '/music/downloaded.m4a'),
        downloadSong('yt-missing', 'Missing Download', '/music/lost.m4a'),
        downloadSong('yt-failed', 'Failed Download', '', status: 'FAILED'),
        downloadSong(
          'yt-deleted',
          'Deleted Download',
          '/music/deleted.m4a',
          status: 'DELETED',
        ),
      ],
      playlists: {
        'CSTMPL1': {
          'title': 'Road Trip',
          'isPredefined': false,
          'songs': [
            localSong('1', 'Good Song', '/music/ok.mp3'),
            localSong('2', 'Gone Song', '/music/gone.mp3'),
            {'videoId': 'yt-ok', 'title': 'Saved Song', 'artist': 'Artist'},
          ],
        },
        'CSTMPL2': {
          'title': 'Clean List',
          'isPredefined': false,
          'songs': [localSong('1', 'Good Song', '/music/ok.mp3')],
        },
        'CSTMPL3': {
          'title': 'Broken Download List',
          'isPredefined': false,
          'songs': [
            {
              'videoId': 'yt-missing',
              'title': 'Missing Download',
              'artist': 'Artist',
            },
          ],
        },
      },
      fileExists: (path) async => present.contains(path),
    );

    final report = await service.check();

    expect(report.missingLocalFiles.map((item) => item.title), ['Gone Song']);
    expect(report.brokenDownloads.map((item) => item.title).toSet(), {
      'Missing Download',
      'Failed Download',
      'Deleted Download',
    });
    expect(
      report.brokenDownloads
          .firstWhere((item) => item.key == 'yt-failed')
          .isFailed,
      true,
    );
    expect(
      report.brokenDownloads
          .firstWhere((item) => item.key == 'yt-deleted')
          .isRetryable,
      true,
    );
    expect(report.playlistsWithMissingSongs.map((item) => item.title).toSet(), {
      'Road Trip',
      'Broken Download List',
    });
    final roadTrip = report.playlistsWithMissingSongs.firstWhere(
      (item) => item.title == 'Road Trip',
    );
    expect(roadTrip.missing.map((item) => item.title), ['Gone Song']);
    final brokenList = report.playlistsWithMissingSongs.firstWhere(
      (item) => item.title == 'Broken Download List',
    );
    expect(brokenList.missing.single.reason, 'Downloaded file is missing.');
    expect(report.isHealthy, false);
  });

  test('reports cached missing local songs as removable', () async {
    final service = LibraryHealthService(
      localSongs: const [],
      missingLocalSongs: [localSong('gone', 'Cached Gone', '/music/gone.mp3')],
      downloads: const [],
      playlists: const {},
      fileExists: (path) async => false,
    );

    final report = await service.check();
    expect(report.missingLocalFiles, hasLength(1));
    final missing = report.missingLocalFiles.single;
    expect(missing.title, 'Cached Gone');
    expect(missing.isCached, true);
    expect(missing.path, '/music/gone.mp3');
    expect(report.isHealthy, false);
  });

  test(
    'does not report a cached missing local song when its file is back',
    () async {
      final service = LibraryHealthService(
        localSongs: const [],
        missingLocalSongs: [localSong('back', 'Back Again', '/music/back.mp3')],
        downloads: const [],
        playlists: const {},
        fileExists: (path) async => true,
      );

      final report = await service.check();
      expect(report.missingLocalFiles, isEmpty);
      expect(report.isHealthy, true);
    },
  );

  test('groups duplicate local and downloaded songs', () async {
    final service = LibraryHealthService(
      localSongs: [
        localSong('1', 'Blue Moon', '/music/blue.mp3', artist: 'The Tests'),
        localSong(
          '2',
          'Blue Moon',
          '/music/blue-copy.mp3',
          artist: 'the tests',
        ),
        localSong('3', 'Only Once', '/music/only.mp3'),
      ],
      downloads: [
        downloadSong(
          'yt-blue',
          'Blue Moon',
          '/music/blue-download.mp3',
          artist: 'The Tests',
        ),
      ],
      playlists: const {},
      fileExists: (path) async => true,
    );

    final report = await service.check();
    expect(report.duplicateGroups.length, 1);
    final group = report.duplicateGroups.single;
    expect(group.title, 'Blue Moon');
    expect(group.entries.length, 3);
    expect(group.entries.where((entry) => entry.isDownload).length, 1);
    expect(group.downloadKeysToRemove, ['yt-blue']);
  });

  test(
    'does not treat a missing local file as the copy that keeps a download',
    () async {
      final service = LibraryHealthService(
        localSongs: [
          localSong('1', 'Blue Moon', '/music/gone.mp3', artist: 'The Tests'),
        ],
        downloads: [
          downloadSong(
            'yt-blue',
            'Blue Moon',
            '/music/blue.m4a',
            artist: 'The Tests',
          ),
        ],
        playlists: const {},
        fileExists: (path) async => path == '/music/blue.m4a',
      );

      final report = await service.check();
      expect(report.duplicateGroups, isEmpty);
      expect(report.missingLocalFiles.single.title, 'Blue Moon');
      expect(report.brokenDownloads, isEmpty);
    },
  );

  test(
    'ignores a missing duplicate download when choosing a copy to keep',
    () async {
      final service = LibraryHealthService(
        localSongs: const [],
        downloads: [
          downloadSong(
            'yt-lost',
            'Blue Moon',
            '/music/lost.m4a',
            artist: 'The Tests',
          ),
          downloadSong(
            'yt-good',
            'Blue Moon',
            '/music/blue.m4a',
            artist: 'The Tests',
          ),
          downloadSong(
            'yt-extra',
            'Blue Moon',
            '/music/extra.m4a',
            artist: 'The Tests',
          ),
        ],
        playlists: const {},
        fileExists: (path) async =>
            path == '/music/blue.m4a' || path == '/music/extra.m4a',
      );

      final report = await service.check();
      expect(report.duplicateGroups, hasLength(1));
      final group = report.duplicateGroups.single;
      expect(group.entries.map((entry) => entry.downloadKey).toList(), [
        'yt-good',
        'yt-extra',
      ]);
      expect(group.downloadKeysToRemove, ['yt-extra']);
    },
  );

  test(
    'keeps the first download when every duplicate copy is downloaded',
    () async {
      const group = DuplicateSongGroup(
        key: 'song:blue|artist',
        title: 'Blue Moon',
        artist: 'Artist',
        entries: [
          DuplicateSongEntry(
            source: 'Downloads',
            song: {},
            videoId: 'yt-1',
            downloadKey: 'yt-1',
          ),
          DuplicateSongEntry(
            source: 'Downloads',
            song: {},
            videoId: 'yt-2',
            downloadKey: 'yt-2',
          ),
        ],
      );
      expect(group.downloadKeysToRemove, ['yt-2']);
    },
  );

  test('reports a healthy library', () async {
    final service = LibraryHealthService(
      localSongs: [localSong('1', 'Song', '/music/song.mp3')],
      downloads: [downloadSong('yt-1', 'Saved', '/music/saved.mp3')],
      playlists: {
        'CSTMPL1': {
          'title': 'List',
          'songs': [
            localSong('1', 'Song', '/music/song.mp3'),
            {'videoId': 'yt-1', 'title': 'Saved'},
          ],
        },
      },
      fileExists: (path) async => true,
    );

    final report = await service.check();
    expect(report.isHealthy, true);
    expect(report.totalIssues, 0);
  });

  test('removes only missing songs from a playlist copy', () {
    final playlist = {
      'title': 'Road Trip',
      'isPredefined': false,
      'songs': [
        {'videoId': 'local:1', 'title': 'Keep'},
        {'videoId': 'local:2', 'title': 'Remove'},
        'bad entry',
      ],
    };
    final songs = playlist['songs'] as List;
    final cleaned = LibraryHealthService.playlistWithoutMissingSongs(playlist, [
      LibraryHealthService.songIdentityKey(songs[1] as Map),
    ]);
    expect(
      (cleaned['songs'] as List).whereType<Map>().map(
        (song) => song['videoId'],
      ),
      ['local:1'],
    );
    expect((playlist['songs'] as List).length, 3);
  });
}
