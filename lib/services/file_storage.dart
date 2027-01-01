import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:audiotags/audiotags.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:share_plus/share_plus.dart';

import '../utils/desktop_file_picker.dart';
import '../utils/enhanced_image.dart';
import '../utils/url_policy.dart';
import 'backup_restore.dart';
import 'download_manager.dart';
import 'favourites_manager.dart';
import 'history_manager.dart';
import 'library.dart';
import 'download_utils.dart';
import 'settings_manager.dart';

class FileStorage {
  static const String defaultPath = '';
  static const int maxFileNameBytes = 255;
  static const Duration coverFetchTimeout = Duration(seconds: 8);
  static final Set<String> _reservedMusicPaths = {};
  static final Set<String> _reservedBackupPaths = {};
  late StoragePaths _storagePaths;
  Directory? _defaultDirectory;

  /// Test hook: replaces the Linux application support folder lookup.
  static Future<Directory> Function()? debugApplicationSupportDirectory;

  FileStorage._();

  String get musicPath => _storagePaths.musicPath;
  String get backupPath => _storagePaths.backupPath;

  /// Returns true when [candidate] is a file below [root] after normalizing
  /// both paths and resolving symbolic links. Paths outside [root] and the
  /// root itself are rejected.
  static bool isPathWithin(String root, String candidate) {
    if (root.trim().isEmpty || candidate.trim().isEmpty) return false;
    final rootPath = path.normalize(path.absolute(root));
    final targetPath = path.normalize(path.absolute(candidate));
    if (!path.isWithin(rootPath, targetPath)) return false;
    return path.isWithin(_resolvePath(rootPath), _resolvePath(targetPath));
  }

  /// Resolves symbolic links in [absolutePath]. When the path does not exist,
  /// the deepest existing parent is resolved and the rest is appended.
  static String _resolvePath(String absolutePath) {
    var current = absolutePath;
    final remaining = <String>[];
    while (true) {
      try {
        final resolved = File(current).resolveSymbolicLinksSync();
        return remaining.isEmpty
            ? resolved
            : path.joinAll([resolved, ...remaining.reversed]);
      } on FileSystemException {
        final parent = path.dirname(current);
        if (parent == current) return absolutePath;
        remaining.add(path.basename(current));
        current = parent;
      }
    }
  }

  static String _truncateToUtf8Bytes(String value, int maxBytes) {
    if (maxBytes <= 0) return '';
    if (utf8.encode(value).length <= maxBytes) return value;
    final result = StringBuffer();
    var used = 0;
    for (final rune in value.runes) {
      final char = String.fromCharCodes([rune]);
      final length = utf8.encode(char).length;
      if (used + length > maxBytes) break;
      result.write(char);
      used += length;
    }
    return result.toString();
  }

  /// Builds a download file name that is safe and at most 255 UTF-8 bytes.
  static String musicFileName(
    String title, {
    String extension = 'm4a',
    int number = 0,
  }) {
    var base = sanitizeSongFileName(title).trim();
    if (base.isEmpty) base = 'audio';
    final suffix = number == 0 ? '.$extension' : '($number).$extension';
    final maxBaseBytes = maxFileNameBytes - utf8.encode(suffix).length;
    final shortened = _truncateToUtf8Bytes(base, maxBaseBytes).trim();
    final name = shortened.isEmpty
        ? _truncateToUtf8Bytes('audio', maxBaseBytes)
        : shortened;
    return '$name$suffix';
  }

  bool isPathInMusicFolder(String candidate) =>
      isPathWithin(musicPath, candidate);

  static Future<FileStorage> create({Directory? defaultDirectory}) async {
    final instance = FileStorage._().._defaultDirectory = defaultDirectory;
    await instance.setupPaths();
    return instance;
  }

  Future<void> setupPaths() async {
    final settings = GetIt.I<SettingsManager>();
    final configured = settings.appFolder;
    final directory = configured.isEmpty
        ? await _getAppDirectory()
        : Directory(configured);

    if (await _trySetupPaths(directory)) {
      if (configured.isEmpty && settings.appFolder != directory.path) {
        settings.appFolder = directory.path;
      }
      return;
    }

    final fallback = await _getAppDirectory();
    if (!await _trySetupPaths(fallback)) {
      throw StateError('Cannot create the Music Jester folders.');
    }
    // Keep a configured custom folder value so the app tries it again later.
    if (configured.isEmpty && settings.appFolder != fallback.path) {
      settings.appFolder = fallback.path;
    }
  }

  Future<bool> _trySetupPaths(Directory directory) async {
    try {
      final backupPath = path.join(directory.path, 'Back Up');
      final musicPath = path.join(directory.path, 'Music');
      await _getDirectory(backupPath);
      await _getDirectory(musicPath);
      _storagePaths = StoragePaths(
        basePath: directory.path,
        backupPath: backupPath,
        musicPath: musicPath,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String> saveBackUp(Map data) async {
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = '${timestamp}_backup';
    if (!(await requestPermissions())) return "";
    final directory = await _getDirectory(_storagePaths.backupPath);

    // Pick and reserve the name without an await. Two backups in the same
    // second therefore get different files instead of overwriting each other.
    File? target;
    var number = 0;
    while (target == null) {
      final name = number == 0
          ? '$fileName.json'
          : '$fileName($number).json';
      final candidate = File(path.join(directory.path, name));
      final key = path.normalize(path.absolute(candidate.path));
      if (!_reservedBackupPaths.contains(key) && !candidate.existsSync()) {
        _reservedBackupPaths.add(key);
        target = candidate;
      } else {
        number++;
      }
    }
    final reservedKey = path.normalize(path.absolute(target.path));
    final temp = File(
      path.join(
        directory.path,
        '.${path.basename(target.path)}.'
        '${DateTime.now().microsecondsSinceEpoch}.tmp',
      ),
    );
    try {
      await temp.writeAsString(jsonEncode(data), flush: true);
      await temp.rename(target.path);
      return target.path;
    } catch (e) {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {}
      rethrow;
    } finally {
      _reservedBackupPaths.remove(reservedKey);
    }
  }

  /// Shares a backup and returns its file name on success.
  ///
  /// Returns null when the user dismisses the share sheet. Throws when sharing
  /// is not available on the platform.
  Future<String?> shareBackUp(Map data) async {
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = '${timestamp}_backup.json';
    final params = ShareParams(
      files: [
        XFile.fromData(utf8.encode(jsonEncode(data)), mimeType: 'text/plain'),
      ],
      fileNameOverrides: [fileName],
    );
    final result = await SharePlus.instance.share(params);
    if (result.status == ShareResultStatus.success) return fileName;
    if (result.status == ShareResultStatus.dismissed) return null;
    throw StateError('Sharing backups is not available.');
  }

  String _coverUrlForSong(Map song) {
    final thumbnails = song['thumbnails'];
    final firstThumbnail = thumbnails is List && thumbnails.isNotEmpty
        ? thumbnails.first
        : null;
    final imageUrl = firstThumbnail is Map
        ? firstThumbnail['url']?.toString()
        : null;
    if (imageUrl == null) return '';
    return allowedNetworkUrl(getEnhancedImage(imageUrl));
  }

  /// Fetches cover art with a timeout. Returns null when it cannot be loaded.
  Future<Uint8List?> fetchCoverArt(
    Map song, {
    Duration timeout = coverFetchTimeout,
  }) async {
    final coverUrl = _coverUrlForSong(song);
    if (coverUrl.isEmpty) return null;
    final client = Client();
    try {
      final Response res = await client
          .get(Uri.parse(coverUrl))
          .timeout(timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return res.bodyBytes;
      }
    } catch (_) {
      // A missing cover must not stop the download.
    } finally {
      client.close();
    }
    return null;
  }

  Tag _songTag(Map song, Uint8List? pictureBytes) {
    final artists = song['artists'];
    final album = song['album'];
    return Tag(
      title: song['title']?.toString(),
      trackArtist: artists is List
          ? artists
                .map(
                  (artist) => artist is Map
                      ? artist['name']?.toString()
                      : artist?.toString(),
                )
                .whereType<String>()
                .join(',')
          : null,
      album: album is Map ? album['name']?.toString() : null,
      pictures: pictureBytes == null || pictureBytes.isEmpty
          ? <Picture>[]
          : [
              Picture(
                bytes: pictureBytes,
                pictureType: PictureType.coverFront,
              ),
            ],
    );
  }

  Future<File?> saveMusic(List<int> data, Map song, {extension = 'm4a'}) async {
    final title = song['title']?.toString() ?? '';
    if (!(await requestPermissions())) return null;
    Directory directory = await _getDirectory(_storagePaths.musicPath);

    // Pick and reserve the name without an await. Two downloads with the same
    // title therefore cannot choose the same path at the same time.
    File? file;
    var number = 0;
    while (file == null) {
      final name = musicFileName(
        title,
        extension: extension,
        number: number,
      );
      final candidate = File(path.join(directory.path, name));
      final key = path.normalize(path.absolute(candidate.path));
      if (!_reservedMusicPaths.contains(key) && !candidate.existsSync()) {
        _reservedMusicPaths.add(key);
        file = candidate;
      } else {
        number++;
      }
    }
    final reservedKey = path.normalize(path.absolute(file.path));
    try {
      await DownloadTransfer.saveVerifiedFile(
        file: file,
        data: data,
        writeTags: (file) async {
          final pictureBytes = await fetchCoverArt(song);
          await AudioTags.write(file.path, _songTag(song, pictureBytes));
        },
      );
      return file;
    } catch (e) {
      return null;
    } finally {
      _reservedMusicPaths.remove(reservedKey);
    }
  }

  /// Moves a completed part file into the music folder and adds tags.
  ///
  /// The audio bytes are not written again. [coverArt] can be fetched while
  /// the audio downloads. If writing tags fails and the file is still valid
  /// audio, the file is kept without tags.
  Future<File?> saveDownloadedFile(
    File partFile,
    Map song, {
    required int expectedBytes,
    Uint8List? coverArt,
    String extension = 'm4a',
  }) async {
    final title = song['title']?.toString() ?? '';
    if (!(await requestPermissions())) return null;
    Directory directory = await _getDirectory(_storagePaths.musicPath);
    File? file;
    var number = 0;
    while (file == null) {
      final name = musicFileName(
        title,
        extension: extension,
        number: number,
      );
      final candidate = File(path.join(directory.path, name));
      final key = path.normalize(path.absolute(candidate.path));
      if (!_reservedMusicPaths.contains(key) && !candidate.existsSync()) {
        _reservedMusicPaths.add(key);
        file = candidate;
      } else {
        number++;
      }
    }
    final reservedKey = path.normalize(path.absolute(file.path));
    final token =
        '${DateTime.now().microsecondsSinceEpoch}_${math.Random().nextInt(1 << 32)}';
    final temp = File(
      path.join(
        directory.path,
        '.mj_tmp_$token${path.extension(file.path)}',
      ),
    );
    try {
      final actual = await partFile.length();
      if (actual != expectedBytes) return null;
      await partFile.rename(temp.path);
      try {
        await AudioTags.write(temp.path, _songTag(song, coverArt));
      } catch (_) {
        // Keep the file only if it is still valid audio without new tags.
        await DownloadTransfer.verifyAudioHeader(temp);
      }
      if (await file.exists()) {
        throw FileSystemException('Target file already exists', file.path);
      }
      await temp.rename(file.path);
      return file;
    } catch (_) {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {}
      return null;
    } finally {
      _reservedMusicPaths.remove(reservedKey);
    }
  }

  /// Picks a backup file, or returns null when the user cancels.
  Future<XFile?> pickBackupFile(BuildContext context) async {
    if (!(await requestPermissions())) return null;
    if (!context.mounted) return null;
    if (Platform.isLinux) {
      final path = await showDesktopFilePicker(
        context,
        initialDirectory: _storagePaths.backupPath,
        allowedExtensions: const ['json'],
      );
      return path == null ? null : XFile(path);
    }
    final file = await FilePicker.pickFile(
      initialDirectory: _storagePaths.backupPath,
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    return file?.xFile;
  }

  /// Applies backup data that was already decoded and confirmed by the user.
  /// All sections are checked first. A failed restore puts old data back.
  Future<bool> applyBackup(Map<String, dynamic> data) async {
    return BackupRestoreService(
      settings: GetIt.I<SettingsManager>(),
      favourites: GetIt.I<FavouritesManager>(),
      library: GetIt.I<LibraryService>(),
      history: GetIt.I<HistoryManager>().songs,
      downloads: GetIt.I<DownloadManager>(),
    ).applyBackup(data);
  }

  Future<Directory> _getAppDirectory() async {
    final override = _defaultDirectory;
    if (override != null) return override;
    if (Platform.isAndroid) {
      final base = await getExternalStorageDirectory();
      return Directory(path.join(base!.path, 'Music Jester'));
    }
    if (Platform.isLinux) {
      // The app support folder is writable in the Flatpak sandbox. The
      // Downloads folder is read-only there.
      final base =
          await (debugApplicationSupportDirectory?.call() ??
              getApplicationSupportDirectory());
      return Directory(path.join(base.path, 'Music Jester'));
    }
    if (Platform.isWindows) {
      final downloads = await getDownloadsDirectory();
      final base = downloads ?? await getApplicationDocumentsDirectory();
      return Directory(path.join(base.path, 'Music Jester'));
    }
    return await getApplicationDocumentsDirectory();
  }

  Future<Directory> _getDirectory(String pathString) async {
    Directory dir = Directory(pathString);
    if (!(await dir.exists())) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<bool> requestPermissions() async {
    // Music Jester uses app-specific storage on Android, so no broad
    // storage permission is needed. Desktop platforms also need none.
    return true;
  }
}

class StoragePaths {
  String basePath;
  String backupPath;
  String musicPath;
  StoragePaths({
    required this.basePath,
    required this.backupPath,
    required this.musicPath,
  });
}
