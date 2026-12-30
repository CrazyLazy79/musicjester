import 'dart:async';
import 'dart:io';

import 'package:get_it/get_it.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/services/yt_audio_stream.dart';

/// Plays Music Jester tracks in the VLC desktop player.
class VlcPlayerService {
  static Process? _process;

  /// Flatpak has no VLC inside the sandbox, so the option is hidden there.
  static bool get isSupported =>
      Platform.isLinux && Platform.environment['FLATPAK_ID'] == null;

  static bool get isInstalled {
    if (!isSupported) return false;

    final path = Platform.environment['PATH'] ?? '';
    for (final directory in path.split(':')) {
      if (directory.isEmpty) continue;
      if (File('$directory/vlc').existsSync()) return true;
    }
    return File('/usr/bin/vlc').existsSync() ||
        File('/usr/local/bin/vlc').existsSync();
  }

  static Future<void> playSong(Map<String, dynamic> song) async {
    if (!isInstalled) {
      throw Exception('VLC is not installed.');
    }

    final videoId = song['videoId']?.toString();
    if (videoId == null || videoId.isEmpty) {
      throw Exception('This song has no video ID.');
    }

    String source;
    final download = GetIt.I<DownloadManager>().getDownload(videoId);
    final path = download?['path'] as String?;
    if (download?['status'] == 'DOWNLOADED' &&
        path != null &&
        await File(path).exists()) {
      source = path;
    } else {
      final quality = GetIt.I<SettingsManager>().streamingQuality.name
          .toLowerCase();
      source = await resolveAudioUrl(videoId, quality: quality);
    }

    final oldProcess = _process;
    _process = null;
    oldProcess?.kill();

    final title = song['title']?.toString();
    final artists = (song['artists'] as List?)
        ?.map((artist) => artist['name'])
        .whereType<String>()
        .join(', ');

    final args = <String>[
      '--no-video',
      '--no-video-title-show',
      '--no-qt-privacy-ask',
      '--no-metadata-network-access',
      if (title != null && title.isNotEmpty) '--meta-title=$title',
      if (artists != null && artists.isNotEmpty) '--meta-artist=$artists',
      source,
    ];

    final environment = Map<String, String>.from(Platform.environment);
    // The Flutter bundle adds its own libraries to LD_LIBRARY_PATH. VLC must
    // not load those libraries, or it exits before it opens a window.
    environment['LD_LIBRARY_PATH'] = '';
    environment['LD_PRELOAD'] = '';
    final process = await Process.start('vlc', args, environment: environment);
    _process = process;
    process.stdout.drain<void>();
    process.stderr.drain<void>();
  }
}
