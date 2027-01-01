import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/lastfm_service.dart';
import 'package:gyawun/services/scrobble_tracker.dart';
import 'package:just_audio_background/just_audio_background.dart';

class _FakeLastFmService implements LastFmService {
  final scrobbles = <Map<String, Object?>>[];
  final nowPlaying = <Map<String, Object?>>[];

  @override
  Future<void> scrobble({
    required String artist,
    required String title,
    String? album,
    int? durationSeconds,
    DateTime? playedAt,
  }) async {
    scrobbles.add({
      'artist': artist,
      'title': title,
      'album': album,
      'durationSeconds': durationSeconds,
    });
  }

  @override
  Future<void> updateNowPlaying({
    required String artist,
    required String title,
    String? album,
    int? durationSeconds,
  }) async {
    nowPlaying.add({
      'artist': artist,
      'title': title,
      'album': album,
      'durationSeconds': durationSeconds,
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeLastFmService lastFm;
  late ScrobbleTracker tracker;

  setUp(() async {
    await GetIt.I.reset();
    lastFm = _FakeLastFmService();
    GetIt.I.registerSingleton<LastFmService>(lastFm);
    tracker = ScrobbleTracker();
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  MediaItem item({Duration? duration}) => MediaItem(
    id: 'video-1',
    title: 'Long Track',
    artist: 'Test Artist',
    duration: duration,
    extras: const {'videoId': 'video-1'},
  );

  test('uses the known item duration when player duration is null', () {
    tracker.start(item(duration: const Duration(seconds: 100)));
    tracker.maybeScrobble(
      const Duration(seconds: 60),
      playing: true,
      totalDuration: null,
    );

    expect(lastFm.scrobbles, hasLength(1));
    expect(lastFm.scrobbles.single['durationSeconds'], 100);
  });

  test('does not scrobble before half of the known item duration', () {
    tracker.start(item(duration: const Duration(seconds: 100)));
    tracker.maybeScrobble(
      const Duration(seconds: 40),
      playing: true,
      totalDuration: null,
    );

    expect(lastFm.scrobbles, isEmpty);
  });

  test('uses the player duration when it is available', () {
    tracker.start(item(duration: const Duration(seconds: 300)));
    tracker.maybeScrobble(
      const Duration(seconds: 60),
      playing: true,
      totalDuration: const Duration(seconds: 100),
    );

    expect(lastFm.scrobbles, hasLength(1));
    expect(lastFm.scrobbles.single['durationSeconds'], 100);
  });
}
