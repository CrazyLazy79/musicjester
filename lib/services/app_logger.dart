import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'secret_box.dart';

/// Writes app errors and events to a small local log file.
///
/// The log stays on the device. Users can copy it from
/// Settings > About > Recent problems.
class AppLogger {
  static const int _maxBytes = 256 * 1024;
  static File? _file;
  static Future<void>? _initializing;
  static Future<void> _writeQueue = Future.value();

  static Future<void> init() {
    return _initializing ??= _init();
  }

  static Future<void> _init() async {
    try {
      final support = await getApplicationSupportDirectory();
      final dir = Directory(p.join(support.path, 'logs'));
      await dir.create(recursive: true);
      final file = File(p.join(dir.path, 'music-jester.log'));
      if (await file.exists() && await file.length() > _maxBytes) {
        await file.delete();
      }
      _file = file;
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
    // URLs in errors (for example from the audio player) can hold a server
    // token. Hide login values before they reach the log.
    unawaited(_write(tag, redactSecrets(buffer.toString())));
  }

  static Future<void> _write(String tag, String message) async {
    debugPrint('[$tag] $message');
    _writeQueue = _writeQueue.then((_) async {
      final file = _file;
      if (file == null) return;
      try {
        final timestamp = DateTime.now().toIso8601String();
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

  static Future<void> clear() async {
    try {
      await _writeQueue;
      final file = _file;
      if (file != null && await file.exists()) {
        await file.writeAsString('', flush: true);
      }
    } catch (_) {}
  }
}
