import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'app_logger.dart';
import 'last_error.dart';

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
  LastErrorRecord? lastError,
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
    ..writeln('OS: $osVersion')
    ..writeln('Last app error: ${lastError?.shareLine ?? 'none'}');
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
  final lastError = await AppLogger.readLastError();
  return buildShareLogs(
    version: info.version,
    buildNumber: info.buildNumber,
    platform: Platform.operatingSystem,
    device: await _deviceSummary(),
    osVersion: Platform.operatingSystemVersion,
    log: log,
    lastError: lastError,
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
      if (Platform.environment['FLATPAK_ID'] != null) {
        // Inside Flatpak, /etc/os-release describes the runtime. The host
        // distro name is at /run/host/os-release.
        try {
          final host = hostOsPrettyName(
            File('/run/host/os-release').readAsStringSync(),
          );
          if (host != null) return host;
        } catch (_) {
          // Use linuxInfo below.
        }
      }
      final info = await plugin.linuxInfo;
      if (info.prettyName.isNotEmpty) return info.prettyName;
    }
  } catch (_) {
    // Use the plain OS version below.
  }
  return Platform.operatingSystemVersion;
}

/// Reads the PRETTY_NAME value from an os-release file. Returns null when it
/// is missing or empty.
String? hostOsPrettyName(String content) {
  for (final line in content.split('\n')) {
    final trimmed = line.trim();
    if (!trimmed.startsWith('PRETTY_NAME=')) continue;
    var value = trimmed.substring('PRETTY_NAME='.length).trim();
    if (value.length >= 2 &&
        (value.startsWith('"') || value.startsWith("'")) &&
        value.endsWith(value[0])) {
      value = value.substring(1, value.length - 1);
    }
    return value.isEmpty ? null : value;
  }
  return null;
}
