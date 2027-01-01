import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/screens/settings/backup_storage/cubit/backup_storage_cubit.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/file_storage.dart';
import 'package:gyawun/services/library.dart';
import 'package:gyawun/services/settings_manager.dart';

class _FakeSettingsManager extends ChangeNotifier implements SettingsManager {
  @override
  String get appFolder => '';

  @override
  List<String> get recentFolders => const [];

  @override
  Future<void> addRecentFolder(String path) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFileStorage implements FileStorage {
  String? sharedName;
  Object? shareError;
  int shareCalls = 0;

  @override
  Future<String?> shareBackUp(Map data) async {
    shareCalls++;
    if (shareError != null) throw shareError!;
    return sharedName;
  }

  @override
  Future<String> saveBackUp(Map data) async => '';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDownloadManager extends ChangeNotifier implements DownloadManager {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLibraryService extends ChangeNotifier implements LibraryService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

({_FakeFileStorage storage, BackupStorageCubit cubit}) _createCubit() {
  GetIt.I.registerSingleton<SettingsManager>(_FakeSettingsManager());
  final storage = _FakeFileStorage();
  GetIt.I.registerSingleton<FileStorage>(storage);
  GetIt.I.registerSingleton<DownloadManager>(_FakeDownloadManager());
  GetIt.I.registerSingleton<LibraryService>(_FakeLibraryService());
  final cubit = BackupStorageCubit();
  addTearDown(cubit.close);
  return (storage: storage, cubit: cubit);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    await GetIt.I.reset();
  });

  test(
    'share success reports the backup file name, not the raw result',
    () async {
      final fakes = _createCubit();
      fakes.storage.sharedName = '20260101_120000_backup.json';

      await fakes.cubit.backup(action: 'Share', items: const []);

      expect(fakes.storage.shareCalls, 1);
      final result = fakes.cubit.state.lastResult;
      expect(result, isA<BackupSuccess>());
      expect((result as BackupSuccess).path, '20260101_120000_backup.json');
      expect(fakes.cubit.state.isBusy, false);
    },
  );

  test('dismissed share sheet does not report success or failure', () async {
    final fakes = _createCubit();
    fakes.storage.sharedName = null;

    await fakes.cubit.backup(action: 'Share', items: const []);

    expect(fakes.storage.shareCalls, 1);
    expect(fakes.cubit.state.lastResult, isNull);
    expect(fakes.cubit.state.isBusy, false);
  });

  test('unavailable share reports a backup failure', () async {
    final fakes = _createCubit();
    fakes.storage.shareError = StateError('Sharing backups is not available.');

    await fakes.cubit.backup(action: 'Share', items: const []);

    expect(fakes.storage.shareCalls, 1);
    expect(fakes.cubit.state.lastResult, isA<BackupFailure>());
    expect(fakes.cubit.state.isBusy, false);
  });
}
