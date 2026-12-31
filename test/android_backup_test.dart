import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android backups are off and exclude app data', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest.contains('android:allowBackup="false"'), true);
    expect(
      manifest.contains('android:fullBackupContent="@xml/backup_rules"'),
      true,
    );
    expect(
      manifest.contains(
        'android:dataExtractionRules="@xml/data_extraction_rules"',
      ),
      true,
    );
    final widget = RegExp(
      r'<receiver[^>]*MusicJesterWidgetProvider[^>]*>',
    ).firstMatch(manifest);
    expect(widget?.group(0)?.contains('android:exported="false"'), true);
    final boot = RegExp(
      r'<receiver[^>]*WidgetBootReceiver[^>]*>',
    ).firstMatch(manifest);
    expect(boot?.group(0)?.contains('android:exported="false"'), true);

    for (final name in ['backup_rules.xml', 'data_extraction_rules.xml']) {
      final rules = File(
        'android/app/src/main/res/xml/$name',
      ).readAsStringSync();
      expect(RegExp(r'<exclude[^>]*domain="root"').hasMatch(rules), true);
      expect(RegExp(r'<exclude[^>]*domain="sharedpref"').hasMatch(rules), true);
    }
  });
}
