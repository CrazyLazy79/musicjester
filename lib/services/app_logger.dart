import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'last_error.dart';
import 'secret_box.dart';

/// Writes app errors and events to a small local log file.
///
/// The log stays on the device. Users can copy it from
/// Settings > About > Recent problems.
class AppLogger {
  static const int _maxBytes = 256 * 1024;
  static File? _file;
  static LastErrorStore? _lastErrorStore;
  static Future<void>? _initializing;
  static Future<void> _writeQueue = Future.value();

  static Future<void> init() {
    return _initializing ??= _init();
  }

  static Future<void> _init([Directory? supportDirectory]) async {
    try {
      final support =
          supportDirectory ?? await getApplicationSupportDirectory();
      final dir = Directory(p.join(support.path, 'logs'));
      await dir.create(recursive: true);
      final file = File(p.join(dir.path, 'music-jester.log'));
      if (await file.exists() && await file.length() > _maxBytes) {
        await file.delete();
      }
      _file = file;
      _lastErrorStore = LastErrorStore(
        File(p.join(dir.path, 'last-error.json')),
      );
    } catch (e) {
      debugPrint('Could not start the app log file: $e');
    }
  }

  static void info(String tag, String message) {
    unawaited(_write(tag, redactSecrets(message)));
  }

  static void error(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final buffer = StringBuffer(message);
    if (error != null) buffer.write(' | error: $error');
    if (stackTrace != null) {
      final firstLines = stackTrace
          .toString()
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .take(6)
          .join(' <- ');
      if (firstLines.isNotEmpty) buffer.write(' | stack: $firstLines');
    }
    // URLs and other error text can hold login values or tokens. Remove
    // private data before it reaches the log or the saved last error.
    final record = LastErrorRecord(
      time: DateTime.now(),
      tag: tag,
      message: buffer.toString(),
    );
    // Write this now so an uncaught error can still be read after a crash.
    _lastErrorStore?.writeSync(record);
    unawaited(_write(record.tag, record.message, time: record.time));
  }

  static Future<void> _write(
    String tag,
    String message, {
    DateTime? time,
  }) async {
    debugPrint('[$tag] $message');
    final timestamp = (time ?? DateTime.now()).toIso8601String();
    _writeQueue = _writeQueue.then((_) async {
      final file = _file;
      if (file == null) return;
      try {
        await file.writeAsString(
          '$timestamp [$tag] $message\n',
          mode: FileMode.append,
          flush: false,
        );
        if (await file.length() > _maxBytes) {
          final text = await file.readAsString();
          await file.writeAsString(
            text.substring(text.length - (_maxBytes ~/ 2)),
            flush: true,
          );
        }
      } catch (_) {
        // Logging must never cause an app error.
      }
    });
    await _writeQueue;
  }

  static Future<String> read() async {
    try {
      await _writeQueue;
      final file = _file;
      if (file == null || !await file.exists()) return '';
      return await file.readAsString();
    } catch (_) {
      return '';
    }
  }

  static Future<LastErrorRecord?> readLastError() async {
    final store = _lastErrorStore;
    if (store == null) return null;
    return store.read();
  }

  @visibleForTesting
  static void setLastErrorStoreForTesting(LastErrorStore? store) {
    _lastErrorStore = store;
  }

  @visibleForTesting
  static Future<void> initForTesting(Directory supportDirectory) async {
    await _writeQueue;
    _writeQueue = Future.value();
    _initializing = null;
    _file = null;
    _lastErrorStore = null;
    await _init(supportDirectory);
  }

  static Future<void> clear() async {
    try {
      await _writeQueue;
      final file = _file;
      if (file != null && await file.exists()) {
        await file.writeAsString('', flush: true);
      }
    } catch (_) {}
    await _lastErrorStore?.clear();
  }
}
