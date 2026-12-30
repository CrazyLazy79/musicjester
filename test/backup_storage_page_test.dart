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

class _FakeSettingsManager extends ChangeNotifier implements SettingsManager {
  @override
  String get appFolder => '';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFileStorage implements FileStorage {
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
