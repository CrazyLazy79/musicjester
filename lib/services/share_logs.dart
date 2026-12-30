import 'dart:io';

import 'package:package_info_plus/package_info_plus.dart';

import 'app_logger.dart';

/// How many recent log lines the shared text includes.
const int sharedLogLineLimit = 200;

/// Builds the text for the "Share logs" button: app version, device info and
/// the most recent log lines.
String buildShareLogs({
  required String version,
  required String buildNumber,
  required String platform,
  required String osVersion,
  required String log,
  int maxLines = sharedLogLineLimit,
}) {
  final allLines = log
      .split('\n')
      .where((line) => line.trim().isNotEmpty)
      .toList();
  final lines = allLines.length > maxLines
      ? allLines.sublist(allLines.length - maxLines)
      : allLines;

  final header = StringBuffer()
    ..writeln('Music Jester $version')
    ..writeln('Build: ${buildNumber.isEmpty ? 'unknown' : buildNumber}')
    ..writeln('Platform: $platform')
    ..writeln('OS: $osVersion');
  if (lines.isEmpty) {
    header.writeln('Recent log lines: none');
  } else {
    header.writeln(
      'Recent log lines (last ${lines.length} of ${allLines.length}):',
    );
    header.writeln(lines.join('\n'));
  }
  return header.toString().trimRight();
}

/// Reads the app version, device info and recent log lines from the device.
Future<String> collectShareLogs() async {
  final info = await PackageInfo.fromPlatform();
  final log = await AppLogger.read();
  return buildShareLogs(
    version: info.version,
    buildNumber: info.buildNumber,
    platform: Platform.operatingSystem,
    osVersion: Platform.operatingSystemVersion,
    log: log,
  );
}
