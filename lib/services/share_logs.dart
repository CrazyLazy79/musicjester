import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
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
  required String device,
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
    ..writeln('Device: $device')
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
    device: await _deviceSummary(),
    osVersion: Platform.operatingSystemVersion,
    log: log,
  );
}

/// A short device name: phone model and Android version, Linux distro, or
/// Windows edition. Falls back to the OS version if the lookup fails.
Future<String> _deviceSummary() async {
  final plugin = DeviceInfoPlugin();
  try {
    if (Platform.isAndroid) {
      final info = await plugin.androidInfo;
      final model = '${info.manufacturer} ${info.model}'.trim();
      return '$model, Android ${info.version.release} '
          '(SDK ${info.version.sdkInt})';
    }
    if (Platform.isWindows) {
      final info = await plugin.windowsInfo;
      return '${info.productName} ${info.displayVersion}'.trim();
    }
    if (Platform.isLinux) {
      final info = await plugin.linuxInfo;
      if (info.prettyName.isNotEmpty) return info.prettyName;
    }
  } catch (_) {
    // Use the plain OS version below.
  }
  return Platform.operatingSystemVersion;
}
