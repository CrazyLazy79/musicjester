part of 'backup_storage_cubit.dart';

@immutable
class BackupStorageState {
  final String appFolder;
  final String defaultPath;
  final bool isBusy;

  /// one-shot results
  final BackupResult? lastResult;

  const BackupStorageState({
    required this.appFolder,
    required this.defaultPath,
    this.isBusy = false,
    this.lastResult,
  });

  BackupStorageState copyWith({
    String? appFolder,
    String? defaultPath,
    bool? isBusy,
    BackupResult? lastResult,
  }) {
    return BackupStorageState(
      appFolder: appFolder ?? this.appFolder,
      defaultPath: defaultPath ?? this.defaultPath,
      isBusy: isBusy ?? this.isBusy,
      lastResult: lastResult,
    );
  }
}

sealed class BackupResult {
  const BackupResult();
}

class BackupSuccess extends BackupResult {
  final String path;
  const BackupSuccess(this.path);
}

class BackupFailure extends BackupResult {
  const BackupFailure();
}

class RestoreSuccess extends BackupResult {
  final int relinked;
  const RestoreSuccess({this.relinked = 0});
}

class RestoreFailure extends BackupResult {
  const RestoreFailure();
}
