import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import 'file_storage.dart';
import 'settings_manager.dart';
import 'yt_audio_stream.dart';

class SystemCheckResult {
  final String label;
  final bool ok;
  final String detail;

  const SystemCheckResult(this.label, this.ok, this.detail);

  String get line => '${ok ? 'PASS' : 'FAIL'} $label - $detail';
}

/// Quick checks for Settings > About > Check for problems.
class SystemCheckService {
  static Future<List<SystemCheckResult>> run() async {
    return [
      await _checkNetwork(),
      await checkStreamServer(),
      await _checkStorage(),
      await _checkSettings(),
    ];
  }

  static Future<SystemCheckResult> _checkNetwork() async {
    try {
      final response = await http
          .get(
            Uri.parse('https://www.youtube.com/generate_204'),
            headers: const {'User-Agent': 'MusicJester'},
          )
          .timeout(const Duration(seconds: 8));
      final ok = response.statusCode >= 200 && response.statusCode < 400;
      return SystemCheckResult(
        'Network connection',
        ok,
        ok ? 'YouTube answered.' : 'Unexpected HTTP ${response.statusCode}.',
      );
    } catch (_) {
      return const SystemCheckResult(
        'Network connection',
        false,
        'No connection to YouTube. Check your internet.',
      );
    }
  }

  @visibleForTesting
  static Future<SystemCheckResult> checkStreamServer({
    Future<void> Function(Uri uri)? probe,
  }) async {
    final server = GetIt.I.isRegistered<AudioStreamServer>()
        ? GetIt.I<AudioStreamServer>()
        : null;
    if (server == null || server.isClosed) {
      return const SystemCheckResult(
        'Stream server',
        false,
        'The local audio server did not start.',
      );
    }
    final uri = server.url;
    try {
      if (probe != null) {
        await probe(uri);
      } else {
        final socket = await Socket.connect(
          uri.host,
          uri.port,
          timeout: const Duration(seconds: 3),
        );
        socket.destroy();
      }
      return SystemCheckResult(
        'Stream server',
        true,
        'Local audio server answers on port ${uri.port}.',
      );
    } catch (_) {
      final address = '${uri.scheme}://${uri.host}:${uri.port}';
      return SystemCheckResult(
        'Stream server',
        false,
        'Cannot reach the local audio server at $address.',
      );
    }
  }

  static Future<SystemCheckResult> _checkStorage() async {
    try {
      final storage = GetIt.I<FileStorage>();
      final dir = Directory(storage.musicPath);
      await dir.create(recursive: true);
      final file = File(p.join(dir.path, '.music-jester-check'));
      await file.writeAsString('ok', flush: true);
      final text = await file.readAsString();
      await file.delete();
      if (text != 'ok') {
        return const SystemCheckResult(
          'Storage',
          false,
          'The storage test file could not be read back.',
        );
      }
      return SystemCheckResult(
        'Storage',
        true,
        'Can write to ${storage.musicPath}.',
      );
    } catch (e) {
      return SystemCheckResult('Storage', false, 'Storage failed: $e');
    }
  }

  static Future<SystemCheckResult> _checkSettings() async {
    try {
      final ok = await GetIt.I<SettingsManager>().testWrite();
      return SystemCheckResult(
        'Settings write',
        ok,
        ok
            ? 'Saved and removed a test setting.'
            : 'Could not save a test setting.',
      );
    } catch (e) {
      return SystemCheckResult('Settings write', false, 'Settings failed: $e');
    }
  }
}
