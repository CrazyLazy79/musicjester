import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/download_utils.dart';

void main() {
  final data = Uint8List.fromList(List.generate(8, (i) => i));

  group('Download retry and resume', () {
    test('resumes from the last received byte after a drop', () async {
      final starts = <int>[];
      final progress = <int>[];
      var attempts = 0;

      final bytes = await DownloadTransfer.downloadWithRetry(
        totalBytes: data.length,
        retryDelay: Duration.zero,
        ensureActive: () {},
        onProgress: progress.add,
        onAttemptError: (_, _, attempt) => attempts = attempt,
        openStream: (start, end) {
          starts.add(start);
          final call = starts.length;
          return () async* {
            if (call == 1) {
              yield data.sublist(start, 4);
              throw Exception('connection dropped');
            }
            if (call == 2) {
              yield data.sublist(start, 6);
              throw Exception('connection dropped again');
            }
            yield data.sublist(start, end);
          }();
        },
      );

      expect(starts, [0, 4, 6]);
      expect(attempts, 2);
      expect(bytes, data);
      expect(progress, [4, 6, 8]);
    });

    test('stops after three attempts when every attempt is short', () async {
      final starts = <int>[];
      var errors = 0;

      await expectLater(
        DownloadTransfer.downloadWithRetry(
          totalBytes: data.length,
          retryDelay: Duration.zero,
          ensureActive: () {},
          onAttemptError: (_, _, _) => errors++,
          openStream: (start, end) {
            starts.add(start);
            return Stream.value(<int>[0, 1]);
          },
        ),
        throwsA(
          predicate(
            (error) => error.toString().contains('stopped early'),
            'short stream error',
          ),
        ),
      );

      expect(starts, [0, 2, 4]);
      expect(errors, 3);
    });

    test('rejects a stream that sends more bytes than expected', () async {
      var calls = 0;
      await expectLater(
        DownloadTransfer.downloadWithRetry(
          totalBytes: 4,
          maxAttempts: 1,
          retryDelay: Duration.zero,
          ensureActive: () {},
          openStream: (start, end) {
            calls++;
            return Stream.value(<int>[1, 2, 3, 4, 5]);
          },
        ),
        throwsA(
          predicate(
            (error) => error.toString().contains('too many bytes'),
            'too many bytes error',
          ),
        ),
      );
      expect(calls, 1);
    });

    test('times out and retries when a stream stalls', () async {
      final stalled = StreamController<List<int>>();
      var calls = 0;

      final bytes = await DownloadTransfer.downloadWithRetry(
        totalBytes: 2,
        maxAttempts: 2,
        retryDelay: Duration.zero,
        inactivityTimeout: const Duration(milliseconds: 25),
        ensureActive: () {},
        openStream: (start, end) {
          calls++;
          if (calls == 1) return stalled.stream;
          return Stream.value(<int>[1, 2]);
        },
      );

      expect(calls, 2);
      expect(bytes, [1, 2]);
      await stalled.close();
    });

    test('does not retry after a cancel', () async {
      var active = true;
      var calls = 0;

      await expectLater(
        DownloadTransfer.downloadWithRetry(
          totalBytes: 4,
          retryDelay: Duration.zero,
          ensureActive: () {
            if (!active) throw DownloadCanceledException();
          },
          openStream: (start, end) {
            calls++;
            return () async* {
              yield <int>[0, 1];
              active = false;
              yield <int>[2, 3];
            }();
          },
        ),
        throwsA(isA<DownloadCanceledException>()),
      );
      expect(calls, 1);
    });

    test('resumes from bytes saved before a restart', () async {
      final starts = <int>[];
      final received = <int>[];
      final bytes = await DownloadTransfer.downloadWithRetry(
        totalBytes: data.length,
        initialBytes: data.sublist(0, 4),
        retryDelay: Duration.zero,
        ensureActive: () {},
        openStream: (start, end) {
          starts.add(start);
          return Stream.value(data.sublist(start, end));
        },
        onChunk: received.addAll,
      );
      expect(starts, [4]);
      expect(received, [4, 5, 6, 7]);
      expect(bytes, data);
    });

    test('does not retry a permanent error', () async {
      var calls = 0;
      await expectLater(
        DownloadTransfer.downloadWithRetry(
          totalBytes: 4,
          retryDelay: Duration.zero,
          ensureActive: () {},
          openStream: (start, end) {
            calls++;
            return Stream.error(
              const DownloadPermanentException('Access denied'),
            );
          },
        ),
        throwsA(isA<DownloadPermanentException>()),
      );
      expect(calls, 1);
      expect(
        isRetryableDownloadError(Exception('Last.fm request failed (503)')),
        true,
      );
      expect(isRetryableDownloadError(Exception('HTTP failed: 404')), false);
    });

    test('rejects a non-positive total size', () async {
      await expectLater(
        DownloadTransfer.downloadWithRetry(
          totalBytes: 0,
          ensureActive: () {},
          openStream: (start, end) => const Stream.empty(),
        ),
        throwsException,
      );
    });
  });

  group('Streaming to a file', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('mj-stream-test');
    });

    tearDown(() async {
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    test('writes chunks to disk and resumes after a drop', () async {
      final file = File('${tempDir.path}/song.part');
      final starts = <int>[];
      final progress = <int>[];
      await DownloadTransfer.downloadToFileWithRetry(
        file: file,
        totalBytes: data.length,
        retryDelay: Duration.zero,
        ensureActive: () {},
        onProgress: progress.add,
        openStream: (start, end) {
          starts.add(start);
          final call = starts.length;
          return () async* {
            if (call == 1) {
              yield data.sublist(start, 4);
              throw Exception('connection dropped');
            }
            yield data.sublist(start, end);
          }();
        },
      );

      expect(starts, [0, 4]);
      expect(progress, [4, 8]);
      expect(await file.readAsBytes(), data);
    });

    test('continues from bytes already in the part file', () async {
      final file = File('${tempDir.path}/resume.part');
      await file.writeAsBytes(data.sublist(0, 4), flush: true);
      final starts = <int>[];
      await DownloadTransfer.downloadToFileWithRetry(
        file: file,
        totalBytes: data.length,
        ensureActive: () {},
        openStream: (start, end) {
          starts.add(start);
          return Stream.value(data.sublist(start, end));
        },
      );

      expect(starts, [4]);
      expect(await file.readAsBytes(), data);
    });
  });

  group('Saved file size check', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('mj-size-test');
    });

    tearDown(() async {
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    test('accepts a file with the exact expected size', () async {
      final file = File('${tempDir.path}/good.m4a');
      await file.writeAsBytes(List.filled(8, 1));
      await DownloadTransfer.verifySavedFile(file, 8);
      expect(await file.exists(), true);
    });

    test('deletes a short file and throws', () async {
      final file = File('${tempDir.path}/short.m4a');
      await file.writeAsBytes(List.filled(3, 1));
      await expectLater(
        DownloadTransfer.verifySavedFile(file, 8),
        throwsA(
          predicate(
            (error) => error.toString().contains('incomplete'),
            'file size error',
          ),
        ),
      );
      expect(await file.exists(), false);
    });

    test('deletes a long file and throws', () async {
      final file = File('${tempDir.path}/long.m4a');
      await file.writeAsBytes(List.filled(12, 1));
      await expectLater(
        DownloadTransfer.verifySavedFile(file, 8),
        throwsException,
      );
      expect(await file.exists(), false);
    });
  });

  group('Saved music file', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('mj-save-test');
    });

    tearDown(() async {
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    test('checks the size before tags change the file', () async {
      final file = File('${tempDir.path}/song.m4a');
      final data = List<int>.generate(8, (i) => i);
      var tagWrites = 0;

      await DownloadTransfer.saveVerifiedFile(
        file: file,
        data: data,
        writeTags: (file) async {
          tagWrites++;
          // Tags add bytes, like real audio tags do.
          await file.writeAsBytes([...data, 9, 10, 11, 12], flush: true);
        },
      );

      expect(tagWrites, 1);
      expect(await file.exists(), true);
      expect(await file.readAsBytes(), [...data, 9, 10, 11, 12]);
    });

    test('writes the file again without tags when tag writing fails', () async {
      final file = File('${tempDir.path}/song.m4a');
      final data = List<int>.generate(8, (i) => i + 1);

      await DownloadTransfer.saveVerifiedFile(
        file: file,
        data: data,
        writeTags: (file) async {
          await file.writeAsBytes([...data, 99], flush: true);
          throw Exception('tag write failed');
        },
      );

      expect(await file.exists(), true);
      expect(await file.readAsBytes(), data);
    });

    test('does not delete or overwrite an existing target file', () async {
      final file = File('${tempDir.path}/existing.m4a');
      await file.writeAsBytes([7, 7, 7]);

      await expectLater(
        DownloadTransfer.saveVerifiedFile(
          file: file,
          data: [1, 2, 3],
          writeTags: (file) async {},
        ),
        throwsA(isA<FileSystemException>()),
      );

      expect(await file.readAsBytes(), [7, 7, 7]);
      final leftovers = tempDir
          .listSync()
          .whereType<File>()
          .where((item) => item.path.contains('.tmp'))
          .toList();
      expect(leftovers, isEmpty);
    });
  });

  group('Audio header check', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('mj-header-test');
    });

    tearDown(() async {
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    test('accepts MP4 and WebM headers', () async {
      final mp4 = File('${tempDir.path}/mp4.m4a');
      await mp4.writeAsBytes([0, 0, 0, 24, ...'ftyp'.codeUnits, 0, 0]);
      await DownloadTransfer.verifyAudioHeader(mp4);
      expect(await mp4.exists(), true);

      final webm = File('${tempDir.path}/webm.m4a');
      await webm.writeAsBytes([0x1A, 0x45, 0xDF, 0xA3, 1, 2, 3, 4]);
      await DownloadTransfer.verifyAudioHeader(webm);
      expect(await webm.exists(), true);
    });

    test('deletes a file that does not look like audio', () async {
      final bad = File('${tempDir.path}/bad.m4a');
      await bad.writeAsString('not an audio file');
      await expectLater(
        DownloadTransfer.verifyAudioHeader(bad),
        throwsA(isA<DownloadPermanentException>()),
      );
      expect(await bad.exists(), false);
    });
  });

  group('Download file names', () {
    test('removes the same unsafe characters for save and relink', () {
      expect(sanitizeSongFileName('Back\\slash.dot'), 'Backslashdot');
      expect(sanitizeSongFileName("It's: A/B? (Live)"), 'Its AB Live');
      expect(sanitizeSongFileName('Normal Song'), 'Normal Song');
    });
  });
}
