import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/screens/settings/backup_storage/backup_storage_page.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/file_storage.dart';
import 'package:gyawun/services/library.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:share_plus/share_plus.dart' show XFile;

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
  _FakeFileStorage({this.backupContents});

  String? backupContents;
  bool applyResult = true;
  int pickCalls = 0;
  int applyCalls = 0;

  @override
  Future<XFile?> pickBackupFile(BuildContext context) async {
    pickCalls++;
    final contents = backupContents;
    if (contents == null) return null;
    return XFile.fromData(
      Uint8List.fromList(utf8.encode(contents)),
      name: 'backup.json',
    );
  }

  @override
  Future<bool> applyBackup(Map<String, dynamic> data) async {
    applyCalls++;
    return applyResult;
  }

  @override
  Future<void> setupPaths() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDownloadManager extends ChangeNotifier implements DownloadManager {
  int missingDownloads = 0;
  int findRelinkCalls = 0;

  @override
  int get missingDownloadCount => missingDownloads;

  @override
  Future<void> reInit() async {}

  @override
  Future<Map<String, Map<String, dynamic>>> findRelinkUpdates(
    String folderPath,
  ) async {
    findRelinkCalls++;
    return {};
  }

  @override
  Future<int> applyRelinkUpdates(Map<String, Map<String, dynamic>> updates) {
    return Future.value(0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLibraryService extends ChangeNotifier implements LibraryService {
  @override
  Future<void> reInit() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

String _backupJson({bool withDownload = false}) {
  return jsonEncode({
    'name': 'Music Jester',
    'type': 'backup',
    'version': 2,
    'data': {
      'favourites': {
        'favourite-id': {'videoId': 'favourite-id', 'title': 'Favourite'},
      },
      if (withDownload)
        'downloads': {
          'download-id': {
            'videoId': 'download-id',
            'title': 'Download',
            'status': 'DELETED',
          },
        },
    },
  });
}

({
  _FakeSettingsManager settings,
  _FakeFileStorage storage,
  _FakeDownloadManager downloads,
  _FakeLibraryService library,
})
_registerFakes({String? backupContents, int missingDownloads = 0}) {
  final settings = _FakeSettingsManager();
  final storage = _FakeFileStorage(backupContents: backupContents);
  final downloads = _FakeDownloadManager()..missingDownloads = missingDownloads;
  final library = _FakeLibraryService();
  GetIt.I.registerSingleton<SettingsManager>(settings);
  GetIt.I.registerSingleton<FileStorage>(storage);
  GetIt.I.registerSingleton<DownloadManager>(downloads);
  GetIt.I.registerSingleton<LibraryService>(library);
  return (
    settings: settings,
    storage: storage,
    downloads: downloads,
    library: library,
  );
}

Widget _app(Locale locale) {
  return MaterialApp(
    locale: locale,
    supportedLocales: S.delegate.supportedLocales,
    localizationsDelegates: const [
      S.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    theme: ThemeData.dark(useMaterial3: true),
    home: const BackupStoragePage(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Future<void> drainToast(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  }

  testWidgets('restore confirms the backup and shows success', (tester) async {
    await GetIt.I.reset();
    final fakes = _registerFakes(backupContents: _backupJson());
    addTearDown(GetIt.I.reset);

    await tester.pumpWidget(_app(const Locale('en')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();

    expect(find.text('Restore this backup?'), findsOneWidget);
    expect(find.textContaining('• 1 Favourites'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
    await tester.pumpAndSettle();

    expect(fakes.storage.pickCalls, 1);
    expect(fakes.storage.applyCalls, 1);
    expect(find.text('Restore this backup?'), findsNothing);
    expect(find.text('Data successfully restored'), findsOneWidget);
    await drainToast(tester);
  });

  testWidgets('restore cancel closes the dialog without applying', (
    tester,
  ) async {
    await GetIt.I.reset();
    final fakes = _registerFakes(backupContents: _backupJson());
    addTearDown(GetIt.I.reset);

    await tester.pumpWidget(_app(const Locale('en')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Restore this backup?'), findsNothing);
    expect(fakes.storage.pickCalls, 1);
    expect(fakes.storage.applyCalls, 0);
    expect(find.text('Data successfully restored'), findsNothing);
  });

  testWidgets('restore skip missing downloads applies and shows success', (
    tester,
  ) async {
    await GetIt.I.reset();
    final fakes = _registerFakes(
      backupContents: _backupJson(withDownload: true),
      missingDownloads: 2,
    );
    addTearDown(GetIt.I.reset);

    await tester.pumpWidget(_app(const Locale('en')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
    await tester.pumpAndSettle();

    expect(find.text('Find downloaded files?'), findsOneWidget);
    expect(
      find.textContaining('2 downloaded tracks are not in their old folder'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(TextButton, 'Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Find downloaded files?'), findsNothing);
    expect(fakes.storage.applyCalls, 1);
    expect(fakes.downloads.findRelinkCalls, 0);
    expect(find.text('Data successfully restored'), findsOneWidget);
    await drainToast(tester);
  });

  testWidgets('backup sheet hides Share on Linux', (tester) async {
    await GetIt.I.reset();
    _registerFakes();
    addTearDown(GetIt.I.reset);

    await tester.pumpWidget(_app(const Locale('en')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Backup'));
    await tester.pumpAndSettle();

    expect(find.text('Save'), findsOneWidget);
    expect(
      find.text('Share'),
      Platform.isLinux ? findsNothing : findsOneWidget,
    );
  });

  testWidgets('restore failure shows the failure message', (tester) async {
    await GetIt.I.reset();
    final fakes = _registerFakes(backupContents: _backupJson());
    fakes.storage.applyResult = false;
    addTearDown(GetIt.I.reset);

    await tester.pumpWidget(_app(const Locale('en')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
    await tester.pumpAndSettle();

    expect(fakes.storage.applyCalls, 1);
    expect(find.text('Failed to restore Data'), findsOneWidget);
    await drainToast(tester);
  });

  testWidgets('backup subtitles stay within two lines at narrow width', (
    tester,
  ) async {
    await GetIt.I.reset();
    GetIt.I.registerSingleton<SettingsManager>(_FakeSettingsManager());
    GetIt.I.registerSingleton<FileStorage>(_FakeFileStorage());
    GetIt.I.registerSingleton<DownloadManager>(_FakeDownloadManager());
    GetIt.I.registerSingleton<LibraryService>(_FakeLibraryService());
    addTearDown(GetIt.I.reset);

    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final code in const ['tr', 'fr', 'es', 'it', 'hi', 'ur']) {
      await tester.pumpWidget(_app(Locale(code)));
      await tester.pumpAndSettle();

      final strings = S.of(tester.element(find.byType(BackupStoragePage)));
      for (final text in [
        strings.Migrate_From_Gyawun_Desc,
        strings.Restore_Backup_Subtitle,
      ]) {
        final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: text.length),
        );
        final lineCount = boxes.map((box) => box.top.round()).toSet().length;

        expect(
          lineCount,
          2,
          reason: '$code subtitle should wrap to two lines: "$text"',
        );
        expect(
          paragraph.size.height,
          lessThanOrEqualTo(paragraph.preferredLineHeight * 2 + 0.5),
          reason: '$code subtitle should not grow past two lines: "$text"',
        );
      }
      expect(tester.takeException(), isNull);
    }
  });
}
