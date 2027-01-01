import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/yt_audio_stream.dart';

void main() {
  test('returns the requested part of prefetched bytes', () {
    final bytes = List<int>.generate(10, (i) => i);
    expect(slicePrefetchedBytes(bytes, 0, 3), [0, 1, 2, 3]);
    expect(slicePrefetchedBytes(bytes, 4, 6), [4, 5, 6]);
    // The range can be larger than the saved bytes.
    expect(slicePrefetchedBytes(bytes, 8, 20), [8, 9]);
    expect(slicePrefetchedBytes(bytes, 0, 999), bytes);
  });

  test('returns null for missing or out-of-range bytes', () {
    final bytes = List<int>.generate(5, (i) => i);
    expect(slicePrefetchedBytes(null, 0, 3), isNull);
    expect(slicePrefetchedBytes(const [], 0, 3), isNull);
    expect(slicePrefetchedBytes(bytes, 5, 8), isNull);
    expect(slicePrefetchedBytes(bytes, -1, 2), isNull);
    expect(slicePrefetchedBytes(bytes, 3, 2), isNull);
  });

  test('has no prefetched bytes before a song is fetched', () {
    clearAudioStreamCaches();
    expect(prefetchedAudioSlice('song-1', 'high', 0, 100), isNull);
    expect(prefetchedAudioSlice('song-1', 'low', 0, 100), isNull);
  });

  test('invalidateAudioStream ignores entries that are not cached', () {
    clearAudioStreamCaches();
    expect(invalidateAudioStream('song-1'), false);
    expect(invalidateAudioStream('song-1', quality: 'low'), false);
  });
}
