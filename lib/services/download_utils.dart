import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// Returns true when [value] is safe to use as a download record key and as
/// the name of its `.part` file.
bool isSafeDownloadId(Object? value) {
  if (value is! String) return false;
  if (value.isEmpty || value.length > 128) return false;
  if (value.trim() != value) return false;
  if (value == '.' || value == '..') return false;
  if (value.endsWith('.') || value.endsWith(' ')) return false;
  return !RegExp(r'[\\/:*?"<>|\x00-\x1F\x7F]').hasMatch(value);
}

/// Returns the part-file path for [videoId] inside [musicPath]/.partials, or
/// null when the ID or the resolved path is not safe.
String? safePartialPath(String musicPath, String videoId) {
  if (!isSafeDownloadId(videoId)) return null;
  final partials = p.join(musicPath, '.partials');
  final candidate = p.join(partials, '$videoId.part');
  final root = p.normalize(p.absolute(partials));
  final target = p.normalize(p.absolute(candidate));
  if (!p.isWithin(root, target)) return null;
  return candidate;
}

/// Thrown when the user pauses or cancels a download.
class DownloadCanceledException implements Exception {}

/// Thrown when retrying a download cannot help.
class DownloadPermanentException implements Exception {
  final String message;
  const DownloadPermanentException(this.message);

  @override
  String toString() => message;
}

/// Says if a failed download attempt should be tried again.
bool isRetryableDownloadError(Object error) {
  if (error is DownloadCanceledException ||
      error is DownloadPermanentException ||
      error is ArgumentError ||
      error is FormatException) {
    return false;
  }
  final text = error.toString();
  if (text.contains('FatalFailureException')) return false;
  if (RegExp(
    r'(?:failed|status(?:Code)?)[^0-9]*4(?!29)[0-9][0-9]',
  ).hasMatch(text)) {
    return false;
  }
  return true;
}

/// Shows a byte count in a short form, such as "12.4 MB".
String formatDownloadSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var value = bytes / 1024;
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  final text = value >= 10 || value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
  return '$text ${units[unit]}';
}

/// Removes characters that are not safe in a downloaded music file name.
String sanitizeSongFileName(String title) {
  const avoid = r'[.\*:()"?#/;|\\]';
  return title.replaceAll(RegExp(avoid), '').replaceAll("'", '');
}

/// Downloads, checks and retries one track.
class DownloadTransfer {
  /// Reads from [openStream] starting at the bytes already received.
  /// Retries a failed or short stream up to [maxAttempts] times.
  static Future<Uint8List> downloadWithRetry({
    required int totalBytes,
    required Stream<List<int>> Function(int start, int end) openStream,
    required void Function() ensureActive,
    Uint8List? initialBytes,
    FutureOr<void> Function(List<int> data)? onChunk,
    void Function(int receivedBytes)? onProgress,
    int maxAttempts = 3,
    Duration retryDelay = const Duration(seconds: 2),
    Duration inactivityTimeout = const Duration(seconds: 30),
    void Function(Object error, StackTrace stackTrace, int attempt)?
    onAttemptError,
  }) async {
    if (totalBytes <= 0) {
      throw const DownloadPermanentException('Audio stream has no data.');
    }
    if (maxAttempts < 1) {
      throw ArgumentError.value(maxAttempts, 'maxAttempts');
    }
    final received = BytesBuilder();
    if (initialBytes != null && initialBytes.isNotEmpty) {
      if (initialBytes.length > totalBytes) {
        throw const DownloadPermanentException(
          'Download received too many bytes.',
        );
      }
      received.add(initialBytes);
      onProgress?.call(received.length);
    }
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        ensureActive();
        if (received.length == totalBytes) return received.takeBytes();
        if (attempt > 1) {
          // Wait longer before each new retry.
          await Future.delayed(retryDelay * (1 << (attempt - 2)));
          ensureActive();
        }
        final source = openStream(received.length, totalBytes);
        final stream = source.timeout(
          inactivityTimeout,
          onTimeout: (sink) {
            sink.addError(
              TimeoutException(
                'Download made no progress for '
                '${inactivityTimeout.inSeconds} seconds.',
              ),
            );
            sink.close();
          },
        );
        await for (final data in stream) {
          ensureActive();
          if (data.isEmpty) continue;
          if (received.length + data.length > totalBytes) {
            throw const DownloadPermanentException(
              'Download received too many bytes.',
            );
          }
          received.add(data);
          await onChunk?.call(data);
          onProgress?.call(received.length);
        }
        if (received.length != totalBytes) {
          throw Exception(
            'Download stopped early: ${received.length}/$totalBytes bytes',
          );
        }
        return received.takeBytes();
      } on DownloadCanceledException {
        rethrow;
      } catch (e, s) {
        // A pause or delete can happen while the stream is stalled. Check it
        // before retrying so resume does not wait for a timeout or retry loop.
        ensureActive();
        onAttemptError?.call(e, s, attempt);
        if (attempt == maxAttempts || !isRetryableDownloadError(e)) {
          Error.throwWithStackTrace(e, s);
        }
      }
    }
    throw StateError('Download loop ended without a result.');
  }

  /// Downloads into [file] without keeping the audio in memory.
  ///
  /// Bytes already in [file] are kept, and a retry continues after them.
  /// Each chunk is written when it arrives. The file is flushed only when an
  /// attempt ends, the download stops, or it finishes.
  static Future<void> downloadToFileWithRetry({
    required File file,
    required int totalBytes,
    required Stream<List<int>> Function(int start, int end) openStream,
    required void Function() ensureActive,
    void Function(int receivedBytes)? onProgress,
    int maxAttempts = 3,
    Duration retryDelay = const Duration(seconds: 2),
    Duration inactivityTimeout = const Duration(seconds: 30),
    void Function(Object error, StackTrace stackTrace, int attempt)?
    onAttemptError,
  }) async {
    if (totalBytes <= 0) {
      throw const DownloadPermanentException('Audio stream has no data.');
    }
    if (maxAttempts < 1) {
      throw ArgumentError.value(maxAttempts, 'maxAttempts');
    }
    await file.parent.create(recursive: true);
    var existing = 0;
    if (await file.exists()) {
      existing = await file.length();
      if (existing > totalBytes) {
        await file.delete();
        existing = 0;
      }
    }
    if (existing == totalBytes) {
      ensureActive();
      onProgress?.call(existing);
      return;
    }
    RandomAccessFile? raf;
    var received = existing;
    try {
      raf = await file.open(
        mode: existing == 0 ? FileMode.write : FileMode.append,
      );
      if (existing > 0) {
        await raf.setPosition(existing);
        onProgress?.call(existing);
      }
      for (var attempt = 1; attempt <= maxAttempts; attempt++) {
        try {
          ensureActive();
          if (attempt > 1) {
            await Future.delayed(retryDelay * (1 << (attempt - 2)));
            ensureActive();
          }
          final actual = await raf.length();
          if (actual > totalBytes) {
            throw const DownloadPermanentException(
              'Download received too many bytes.',
            );
          }
          received = actual;
          if (received == totalBytes) {
            await raf.flush();
            return;
          }
          final source = openStream(received, totalBytes);
          final stream = source.timeout(
            inactivityTimeout,
            onTimeout: (sink) {
              sink.addError(
                TimeoutException(
                  'Download made no progress for '
                  '${inactivityTimeout.inSeconds} seconds.',
                ),
              );
              sink.close();
            },
          );
          await for (final data in stream) {
            ensureActive();
            if (data.isEmpty) continue;
            if (received + data.length > totalBytes) {
              throw const DownloadPermanentException(
                'Download received too many bytes.',
              );
            }
            await raf.writeFrom(data);
            received += data.length;
            onProgress?.call(received);
          }
          if (received != totalBytes) {
            throw Exception(
              'Download stopped early: $received/$totalBytes bytes',
            );
          }
          await raf.flush();
          return;
        } on DownloadCanceledException {
          rethrow;
        } catch (e, s) {
          ensureActive();
          onAttemptError?.call(e, s, attempt);
          if (attempt == maxAttempts || !isRetryableDownloadError(e)) {
            Error.throwWithStackTrace(e, s);
          }
          try {
            await raf.flush();
            final actual = await raf.length();
            if (actual <= totalBytes) received = actual;
          } catch (_) {
            // The next attempt reads the real length again.
          }
        }
      }
      throw StateError('Download loop ended without a result.');
    } finally {
      if (raf != null) {
        try {
          await raf.flush();
        } catch (_) {}
        try {
          await raf.close();
        } catch (_) {}
      }
    }
  }

  /// Checks the saved file size. Deletes a short or long file and throws.
  static Future<void> verifySavedFile(File file, int expectedBytes) async {
    final actual = await file.length();
    if (actual != expectedBytes) {
      try {
        await file.delete();
      } catch (_) {}
      throw Exception('Saved file is incomplete: $actual/$expectedBytes bytes');
    }
  }

  /// Writes [data] to [file], checks its size, then lets [writeTags] edit it.
  ///
  /// Tags change the file size, so the size check must run before tags.
  /// When [writeTags] fails, the file is written again without tags.
  static Future<void> saveVerifiedFile({
    required File file,
    required List<int> data,
    required Future<void> Function(File file) writeTags,
  }) async {
    // Write and check a hidden sibling with the same extension, then move it
    // into place. A failure cannot leave a half-written target or delete a
    // file another download owns.
    final directory = file.parent.path;
    final extension = p.extension(file.path);
    final token =
        '${DateTime.now().microsecondsSinceEpoch}_${math.Random().nextInt(1 << 32)}';
    // A short temp name keeps the full path valid when the target name is
    // already close to the 255-byte file name limit.
    final temp = File(p.join(directory, '.mj_tmp_$token$extension'));
    try {
      await temp.parent.create(recursive: true);
      await temp.writeAsBytes(data, flush: true);
      await verifySavedFile(temp, data.length);
      try {
        await writeTags(temp);
      } catch (_) {
        await temp.writeAsBytes(data, flush: true);
      }
      if (await file.exists()) {
        throw FileSystemException('Target file already exists', file.path);
      }
      await temp.rename(file.path);
    } catch (_) {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {}
      rethrow;
    }
  }

  /// Checks that a saved file starts like a known audio format.
  static Future<void> verifyAudioHeader(File file) async {
    final input = await file.open();
    List<int> header;
    try {
      header = await input.read(16);
    } finally {
      await input.close();
    }
    if (!_hasAudioHeader(header)) {
      try {
        await file.delete();
      } catch (_) {}
      throw const DownloadPermanentException(
        'Downloaded file is not valid audio.',
      );
    }
  }

  static bool _hasAudioHeader(List<int> bytes) {
    bool starts(List<int> sig) {
      if (bytes.length < sig.length) return false;
      for (var i = 0; i < sig.length; i++) {
        if (bytes[i] != sig[i]) return false;
      }
      return true;
    }

    if (starts(const [0x49, 0x44, 0x33])) return true; // ID3 (MP3)
    if (starts(const [0x4F, 0x67, 0x67, 0x53])) return true; // OggS
    if (starts(const [0x66, 0x4C, 0x61, 0x43])) return true; // fLaC
    if (starts(const [0x52, 0x49, 0x46, 0x46])) return true; // RIFF/WAV
    if (starts(const [0x1A, 0x45, 0xDF, 0xA3])) return true; // WebM/Matroska
    if (bytes.length >= 8 &&
        bytes[4] == 0x66 &&
        bytes[5] == 0x74 &&
        bytes[6] == 0x79 &&
        bytes[7] == 0x70) {
      return true; // MP4/M4A ftyp atom
    }
    if (bytes.length >= 2 && bytes[0] == 0xFF && (bytes[1] & 0xE0) == 0xE0) {
      return true; // MPEG audio frame
    }
    return false;
  }

  /// Returns song updates for downloads found again in a folder scan.
  ///
  /// A file is linked only when one song and one folder file claim it. This
  /// prevents two records from sharing a file, because deleting one record
  /// would then delete the file used by the other.
  static Map<String, Map<String, dynamic>> planRelink({
    required Map downloads,
    required Map<String, String> filesByName,
    required bool Function(Object? status) isRetryable,
    required String Function(Map song) expectedFileName,
  }) {
    final candidates = <String, Map<String, dynamic>>{};
    final foundPaths = <String, String>{};
    final pathUse = <String, int>{};
    for (final entry in downloads.entries) {
      final raw = entry.value;
      if (raw is! Map) continue;
      final song = Map<String, dynamic>.from(raw);
      if (!isRetryable(song['status'])) continue;
      final oldPath = song['path'];
      var fileName = '';
      if (oldPath is String && oldPath.isNotEmpty) {
        // Accept both POSIX and Windows separators from old backups.
        fileName = oldPath.split(RegExp(r'[\\/]')).last;
      }
      if (fileName.isEmpty) fileName = expectedFileName(song);
      final found = filesByName[fileName];
      if (found == null) continue;
      final key = entry.key.toString();
      candidates[key] = song;
      foundPaths[key] = found;
      pathUse[found] = (pathUse[found] ?? 0) + 1;
    }
    final updates = <String, Map<String, dynamic>>{};
    for (final entry in candidates.entries) {
      final found = foundPaths[entry.key]!;
      if (pathUse[found] != 1) continue;
      final song = entry.value;
      song['path'] = found;
      song['status'] = 'DOWNLOADED';
      updates[entry.key] = song;
    }
    return updates;
  }
}
