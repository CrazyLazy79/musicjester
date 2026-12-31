import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import 'models/update_info.dart';
import 'widgets/update_checking.dart';
import 'widgets/update_dialog.dart';

/// Checks GitHub Releases for a newer Music Jester version.
class UpdateService {
  UpdateService({
    http.Client? client,
    Future<String> Function()? currentVersion,
    bool? android,
    bool? linux,
    bool? windows,
    bool? flatpak,
    this.releasesUrl = defaultReleasesUrl,
  }) : _client = client,
       _currentVersion = currentVersion ?? _packageVersion,
       _android = android,
       _linux = linux,
       _windows = windows,
       _flatpak = flatpak;

  static const String defaultReleasesUrl =
      'https://api.github.com/repos/CrazyLazy79/musicjester/releases?per_page=10';

  static const Map<String, String> _headers = {
    'Accept': 'application/vnd.github+json',
    'User-Agent': 'MusicJester',
  };

  /// Shared service used by the app.
  static final UpdateService instance = UpdateService();

  final http.Client? _client;
  final Future<String> Function() _currentVersion;
  final bool? _android;
  final bool? _linux;
  final bool? _windows;
  final bool? _flatpak;
  final String releasesUrl;

  UpdateInfo? _cachedUpdate;
  bool _autoChecked = false;

  /// Latest update found in this app session, if any.
  UpdateInfo? get cachedUpdate => _cachedUpdate;

  /// Compares two app version strings like `2.0.18-jester5` or `v2.0.18-jester4`.
  /// Returns a positive number when [a] is newer than [b].
  static int compareAppVersions(String a, String b) {
    final left = _parseVersion(a);
    final right = _parseVersion(b);
    if (left == null || right == null) return 0;
    for (var i = 0; i < 3; i++) {
      final diff = left.numbers[i].compareTo(right.numbers[i]);
      if (diff != 0) return diff;
    }
    final leftTag = left.tag;
    final rightTag = right.tag;
    if (leftTag == null && rightTag == null) return 0;
    if (leftTag == null) return 1;
    if (rightTag == null) return -1;
    if (leftTag.name != rightTag.name) {
      return leftTag.name.compareTo(rightTag.name);
    }
    return leftTag.number.compareTo(rightTag.number);
  }

  static ({List<int> numbers, ({String name, int number})? tag})? _parseVersion(
    String value,
  ) {
    final match = RegExp(
      r'^v?(\d+)\.(\d+)\.(\d+)(?:-([A-Za-z]+)(\d+))?(?:\+.*)?$',
    ).firstMatch(value.trim());
    if (match == null) return null;
    return (
      numbers: [
        int.parse(match.group(1)!),
        int.parse(match.group(2)!),
        int.parse(match.group(3)!),
      ],
      tag: match.group(4) == null
          ? null
          : (
              name: match.group(4)!.toLowerCase(),
              number: int.parse(match.group(5)!),
            ),
    );
  }

  /// Reads a GitHub Releases list and returns the newest release when it is
  /// newer than [currentVersion]. Returns null when the app is up to date.
  static UpdateInfo? parseUpdateRelease(
    String body, {
    required String currentVersion,
    required bool android,
    required bool linux,
    bool windows = false,
    bool flatpak = false,
  }) {
    final decoded = jsonDecode(body);
    if (decoded is! List) return null;
    Map? latest;
    String? latestVersion;
    for (final entry in decoded) {
      if (entry is! Map || entry['draft'] == true) continue;
      final tag = entry['tag_name']?.toString() ?? '';
      if (_parseVersion(tag) == null) continue;
      if (latestVersion == null || compareAppVersions(tag, latestVersion) > 0) {
        latest = entry;
        latestVersion = tag;
      }
    }
    if (latest == null || latestVersion == null) return null;
    if (compareAppVersions(latestVersion, currentVersion) <= 0) return null;

    final assets = latest['assets'];
    String? downloadUrl;
    if (assets is List) {
      String? windowsZipUrl;
      for (final asset in assets) {
        if (asset is! Map) continue;
        final name = asset['name']?.toString().toLowerCase() ?? '';
        final isMatch = android
            ? name.endsWith('.apk')
            : flatpak
            ? name.endsWith('.flatpak')
            : linux
            ? name.endsWith('.deb')
            : windows && name.endsWith('-windows-x64-setup.exe');
        if (isMatch) {
          downloadUrl = asset['browser_download_url']?.toString();
          if (downloadUrl != null && downloadUrl.isNotEmpty) break;
          downloadUrl = null;
        } else if (windows && name.endsWith('-windows-x64.zip')) {
          // Releases before the installer only have the portable ZIP.
          final zipUrl = asset['browser_download_url']?.toString();
          if (zipUrl != null && zipUrl.isNotEmpty) windowsZipUrl ??= zipUrl;
        }
      }
      downloadUrl ??= windowsZipUrl;
    }
    downloadUrl ??= latest['html_url']?.toString();
    if (downloadUrl == null || downloadUrl.isEmpty) return null;

    return UpdateInfo(
      version: latestVersion.replaceFirst(RegExp(r'^v'), ''),
      name: latest['name']?.toString() ?? latestVersion,
      body: latest['body']?.toString() ?? '',
      publishedAt: latest['published_at']?.toString() ?? '',
      downloadUrl: downloadUrl,
    );
  }

  static Future<String> _packageVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  Future<http.Response> _fetchReleaseList() {
    final uri = Uri.parse(releasesUrl);
    final client = _client;
    final request = client == null
        ? http.get(uri, headers: _headers)
        : client.get(uri, headers: _headers);
    return request.timeout(const Duration(seconds: 12));
  }

  Future<UpdateInfo?> checkForUpdate() async {
    final currentVersion = await _currentVersion();
    final response = await _fetchReleaseList();
    if (response.statusCode != 200) {
      throw Exception('GitHub returned ${response.statusCode}');
    }
    final update = parseUpdateRelease(
      response.body,
      currentVersion: currentVersion,
      android: _android ?? Platform.isAndroid,
      linux: _linux ?? Platform.isLinux,
      windows: _windows ?? Platform.isWindows,
      flatpak: _flatpak ?? Platform.environment.containsKey('FLATPAK_ID'),
    );
    _cachedUpdate = update;
    return update;
  }

  /// Silent check when the app starts. Shows a dialog when a newer file exists.
  Future<void> autoCheck(BuildContext context) async {
    if (_autoChecked) return;
    _autoChecked = true;
    try {
      final update = await checkForUpdate();
      if (update != null && context.mounted) {
        await showDialog<void>(
          context: context,
          builder: (_) => UpdateDialog(update),
        );
      }
    } catch (_) {
      // Update checks must never stop the app.
    }
  }

  /// Check started from Settings > About.
  Future<void> manualCheck(BuildContext context) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final loadingRoute = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      useSafeArea: true,
      builder: (_) => const UpdateCheckingDialog(),
    );
    navigator.push(loadingRoute);
    // Close only this loading dialog. A back press can close it early.
    void closeLoading() {
      if (loadingRoute.isActive && loadingRoute.isCurrent) {
        navigator.pop();
      }
    }

    try {
      final update = await checkForUpdate();
      closeLoading();
      if (!context.mounted) return;
      if (update != null) {
        await showDialog<void>(
          context: context,
          builder: (_) => UpdateDialog(update),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Music Jester is up to date.')),
        );
      }
    } catch (_) {
      closeLoading();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not check for updates. Check your connection.'),
        ),
      );
    }
  }
}
