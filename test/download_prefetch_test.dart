import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/download_manager.dart';

void main() {
  Map<String, dynamic> song(String id) => {'videoId': id};

  test('prefetch counts already prefetched songs in its limit', () {
    final queue = [
      song('a'),
      song('b'),
      song('c'),
      song('d'),
      song('e'),
    ];
    final picked = DownloadManager.prefetchCandidates(
      queue,
      isPrefetched: (id) => const {'a', 'b', 'c'}.contains(id),
    );
    expect(picked, isEmpty);
  });

  test('prefetch picks only the next three queued songs', () {
    final queue = [song('a'), song('b'), song('c'), song('d')];
    final picked = DownloadManager.prefetchCandidates(
      queue,
      isPrefetched: (_) => false,
    );
    expect(picked.map((item) => item['videoId']), ['a', 'b', 'c']);
  });

  test('prefetch skips empty ids without using a slot', () {
    final queue = [
      song(''),
      song('a'),
      song('b'),
      song('c'),
      song('d'),
    ];
    final picked = DownloadManager.prefetchCandidates(
      queue,
      isPrefetched: (id) => id == 'b',
    );
    expect(picked.map((item) => item['videoId']), ['a', 'c']);
  });

  test('prefetch skips prefetched songs within the window', () {
    final queue = [song('a'), song('b'), song('c'), song('d')];
    final picked = DownloadManager.prefetchCandidates(
      queue,
      isPrefetched: (id) => id == 'b',
    );
    expect(picked.map((item) => item['videoId']), ['a', 'c']);
  });
}
