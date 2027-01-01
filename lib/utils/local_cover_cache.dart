import 'dart:collection';
import 'dart:io';

import 'package:audiotags/audiotags.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

class _CachedCover {
  final int modifiedMs;
  final int size;
  final MemoryImage? image;

  const _CachedCover({
    required this.modifiedMs,
    required this.size,
    required this.image,
  });
}

/// Caches cover art read from downloaded audio files.
///
/// Entries are keyed by file path. A changed modification time or size
/// replaces the old entry. [remove] clears an entry when its file is deleted.
class LocalCoverCache {
  LocalCoverCache._();

  static const int maxEntries = 64;
  static final LinkedHashMap<String, _CachedCover> _covers =
      LinkedHashMap<String, _CachedCover>();
  static final Map<String, Future<MemoryImage?>> _pending = {};

  @visibleForTesting
  static Future<Tag?> Function(String path)? debugTagReader;

  static Future<MemoryImage?> imageForPath(
    String path, {
    Future<Tag?> Function(String path)? tagReader,
  }) async {
    if (path.isEmpty) return null;
    final FileStat stat;
    try {
      stat = await File(path).stat();
    } on FileSystemException {
      remove(path);
      return null;
    }
    if (stat.type == FileSystemEntityType.notFound) {
      remove(path);
      return null;
    }
    final modifiedMs = stat.modified.millisecondsSinceEpoch;
    final size = stat.size;
    final cached = _covers.remove(path);
    if (cached != null &&
        cached.modifiedMs == modifiedMs &&
        cached.size == size) {
      _covers[path] = cached;
      return cached.image;
    }
    final signature = '$path|$modifiedMs|$size';
    final existing = _pending[signature];
    if (existing != null) return existing;
    final future = _readImage(
      path,
      tagReader,
      modifiedMs: modifiedMs,
      size: size,
    );
    _pending[signature] = future;
    try {
      return await future;
    } finally {
      if (identical(_pending[signature], future)) {
        _pending.remove(signature);
      }
    }
  }

  static Future<MemoryImage?> _readImage(
    String path,
    Future<Tag?> Function(String path)? tagReader, {
    required int modifiedMs,
    required int size,
  }) async {
    MemoryImage? image;
    try {
      final reader = tagReader ?? debugTagReader ?? AudioTags.read;
      final tag = await reader(path);
      if (tag != null && tag.pictures.isNotEmpty) {
        final bytes = tag.pictures.first.bytes;
        if (bytes.isNotEmpty) image = MemoryImage(bytes);
      }
    } catch (_) {
      image = null;
    }
    // Store the result only if the file still has the same size and date.
    try {
      final stat = await File(path).stat();
      if (stat.type == FileSystemEntityType.notFound) {
        remove(path);
      } else if (stat.modified.millisecondsSinceEpoch == modifiedMs &&
          stat.size == size) {
        _covers.remove(path);
        _covers[path] = _CachedCover(
          modifiedMs: modifiedMs,
          size: size,
          image: image,
        );
        while (_covers.length > maxEntries) {
          _covers.remove(_covers.keys.first);
        }
      }
    } on FileSystemException {
      remove(path);
    }
    return image;
  }

  static void remove(String path) {
    if (path.isEmpty) return;
    _covers.remove(path);
  }

  @visibleForTesting
  static void clear() {
    _covers.clear();
    _pending.clear();
  }
}
