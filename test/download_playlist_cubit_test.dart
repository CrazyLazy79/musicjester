import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/screens/library/downloads/playlist/cubit/download_playlist_cubit.dart';
import 'package:gyawun/services/download_manager.dart';

class _FakeDownloadManager implements DownloadManager {
  @override
  final ValueNotifier<Map<String, Map>> playlistsNotifier = ValueNotifier({});

  final List<String> updatedIds = [];
  bool failUpdates = false;

  @override
  Future<void> updateStatus(String key, String status) async {
    updatedIds.add(key);
    if (failUpdates) throw Exception('could not update status');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeDownloadManager manager;

  setUp(() async {
    await GetIt.I.reset();
    manager = _FakeDownloadManager();
    GetIt.I.registerSingleton<DownloadManager>(manager);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  test('integrity check catches file and status errors', () async {
    manager.playlistsNotifier.value = {
      'PL1': {
        'title': 'Broken downloads',
        'songs': [
          {
            'videoId': 'missing',
            'path': '/definitely/not/here/song.m4a',
            'status': 'DOWNLOADED',
          },
          {'videoId': 'bad-path', 'path': '\u0000', 'status': 'DOWNLOADED'},
        ],
      },
    };
    manager.failUpdates = true;
    final cubit = DownloadPlaylistCubit('PL1');
    addTearDown(cubit.close);

    await cubit.load();

    final state = cubit.state as DownloadPlaylistLoaded;
    expect(state.songs, hasLength(2));
    expect(manager.updatedIds, containsAll(['missing', 'bad-path']));
  });

  test('closing while the integrity check runs does not emit', () async {
    manager.playlistsNotifier.value = {
      'PL1': {
        'title': 'Playlist',
        'songs': [
          {
            'videoId': 'missing',
            'path': '/definitely/not/here/song.m4a',
            'status': 'DOWNLOADED',
          },
        ],
      },
    };
    final cubit = DownloadPlaylistCubit('PL1');
    final loading = cubit.load();
    await cubit.close();

    await loading;
    expect(cubit.state, isA<DownloadPlaylistLoaded>());
  });
}
