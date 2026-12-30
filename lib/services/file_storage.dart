import 'dart:convert';
import 'dart:io';
import 'package:audiotags/audiotags.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:http/http.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:share_plus/share_plus.dart';

import '../utils/desktop_file_picker.dart';
import '../utils/enhanced_image.dart';
import 'app_logger.dart';
import 'backup_codec.dart';
import 'download_utils.dart';
import 'history_manager.dart';
import 'library.dart';
import 'settings_manager.dart';
import 'favourites_manager.dart';

class FileStorage {
  static const String defaultPath = '';
  late StoragePaths _storagePaths;
  FileStorage._();

  String get musicPath => _storagePaths.musicPath;
  String get backupPath => _storagePaths.backupPath;

  static Future<FileStorage> create() async {
    final instance = FileStorage._();
    await instance.setupPaths();
    return instance;
  }

  Future<void> setupPaths() async {
    final settings = GetIt.I<SettingsManager>();
    var directory = settings.appFolder.isEmpty
        ? await _getAppDirectory()
        : Directory(settings.appFolder);

    if (!await _trySetupPaths(directory)) {
      directory = await _getAppDirectory();
      if (!await _trySetupPaths(directory)) {
        throw StateError('Cannot create the Music Jester folders.');
      }
    }

    if (settings.appFolder != directory.path) {
      settings.appFolder = directory.path;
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
    String timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    String fileName = '${timestamp}_backup';
    if (!(await requestPermissions())) return "";
    Directory directory = await _getDirectory(_storagePaths.backupPath);

    String filePath = path.join(directory.path, '$fileName.json');
    File file = File(filePath);
    try {
      if (await file.exists()) {
        await file.delete();
      }
      File result = await file.writeAsString(jsonEncode(data), flush: true);
      return result.path;
    } catch (e) {
      rethrow;
    }
  }

  Future<String> shareBackUp(Map data) async {
    String timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    String fileName = '${timestamp}_backup.json';
    try {
      final params = ShareParams(
        files: [
          XFile.fromData(utf8.encode(jsonEncode(data)), mimeType: 'text/plain'),
        ],
        fileNameOverrides: [fileName],
      );
      ShareResult result = await SharePlus.instance.share(params);
      return result.raw;
    } catch (e) {
      rethrow;
    }
  }

  Future<File?> saveMusic(List<int> data, Map song, {extension = 'm4a'}) async {
    String fileName = sanitizeSongFileName(song['title']?.toString() ?? '');
    //fileName = Uri.decodeFull(fileName);
    if (!(await requestPermissions())) return null;
    Directory directory = await _getDirectory(_storagePaths.musicPath);

    File file = File(path.join(directory.path, '$fileName.$extension'));
    int number = 1;
    while (file.existsSync()) {
      file = File((path.join(directory.path, '$fileName($number).$extension')));
      number++;
    }
    try {
      await DownloadTransfer.saveVerifiedFile(
        file: file,
        data: data,
        writeTags: (file) async {
          Response res = await get(
            Uri.parse(getEnhancedImage(song['thumbnails'].first['url'])),
          );
          Tag tag = Tag(
            title: song['title'],
            trackArtist: song['artists']
                ?.map((artist) => artist['name'])
                .join(','),
            album: song['album']?['name'],
            pictures: [
              Picture(
                bytes: res.bodyBytes,
                pictureType: PictureType.coverFront,
              ),
            ],
          );
          await AudioTags.write(file.path, tag);
        },
      );
      return file;
    } catch (e) {
      return null;
    }
  }

  /// Picks a backup file, or returns null when the user cancels.
  Future<XFile?> pickBackupFile(BuildContext context) async {
    if (!(await requestPermissions())) return null;
    if (!context.mounted) return null;
    FilePickerResult? picker;
    if (Platform.isLinux) {
      picker = await showDesktopFilePicker(
        context,
        initialDirectory: _storagePaths.backupPath,
        allowedExtensions: const ['json'],
      );
    } else {
      picker = await FilePicker.pickFiles(
        initialDirectory: _storagePaths.backupPath,
        allowMultiple: false,
        withData: true,
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
    }
    if (picker == null || picker.files.isEmpty) return null;
    return picker.files[0].xFile;
  }

  /// Applies backup data that was already decoded and confirmed by the user.
  Future<bool> applyBackup(Map<String, dynamic> data) async {
    try {
      final settings = data['settings'] as Map?;
      final favourites = data['favourites'] as Map?;
      final playlists = data['playlists'] as Map?;
      final history = data['song_history'] as Map?;
      final downloads = data['downloads'] as Map?;

      if (settings != null) {
        final restored = BackupCodec.settingsForRestore(
          settings,
          SettingsManager.privateBackupKeys,
        );
        await GetIt.I<SettingsManager>().setSettings(restored);
      }
      if (favourites != null) {
        await GetIt.I<FavouritesManager>().setFavourites(favourites);
      }
      if (playlists != null) {
        await GetIt.I<LibraryService>().setPlaylists(playlists);
      }
      if (history != null) {
        await GetIt.I<HistoryManager>().songs.setHistory(history);
      }
      if (downloads != null) {
        final restoredDownloads = await BackupCodec.prepareDownloads(
          downloads,
          (filePath) => File(filePath).exists(),
        );
        await GetIt.I<DownloadManager>().setDownloads(restoredDownloads);
      }
      return true;
    } catch (e, s) {
      // A broken, unreadable or unexpected backup file must not crash restore.
      AppLogger.error(
        'backup',
        'Restore failed',
        error: e,
        stackTrace: s,
      );
      return false;
    }
  }

  Future<Directory> _getAppDirectory() async {
    if (Platform.isAndroid) {
      final base = await getExternalStorageDirectory();
      return Directory(path.join(base!.path, 'Music Jester'));
    }
    if (Platform.isWindows || Platform.isLinux) {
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
