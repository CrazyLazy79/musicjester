import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/last_error.dart';
import 'package:gyawun/services/share_logs.dart';

void main() {
  group('buildShareLogs', () {
    test('includes the app version, device info and log lines', () {
      final text = buildShareLogs(
        version: '2.0.18-jester8',
        buildNumber: '2227',
        platform: 'android',
        device: 'Google Pixel 8, Android 15 (SDK 35)',
        osVersion: 'Android 15',
        log: '2026-12-30 [playback] first\n2026-12-30 [playback] second\n',
      );
      expect(text, contains('Music Jester 2.0.18-jester8'));
      expect(text, contains('Build: 2227'));
      expect(text, contains('Platform: android'));
      expect(text, contains('Device: Google Pixel 8, Android 15 (SDK 35)'));
      expect(text, contains('OS: Android 15'));
      expect(text, contains('Last app error: none'));
      expect(text, contains('last 2 of 2'));
      expect(text, contains('first'));
      expect(text, contains('second'));
    });

    test('keeps only the last log lines up to the limit', () {
      final log = List.generate(10, (i) => 'line $i').join('\n');
      final text = buildShareLogs(
        version: '1.0',
        buildNumber: '',
        platform: 'linux',
        device: 'Linux Mint 27',
        osVersion: 'Linux 6.8',
        log: log,
        maxLines: 3,
      );
      expect(text, contains('last 3 of 10'));
      expect(text, contains('line 7'));
      expect(text, contains('line 9'));
      expect(text, isNot(contains('line 6')));
      expect(text, contains('Build: unknown'));
    });

    test('says when there are no log lines', () {
      final text = buildShareLogs(
        version: '1.0',
        buildNumber: '1',
        platform: 'android',
        device: 'Pixel 8',
        osVersion: 'Android',
        log: '\n  \n',
      );
      expect(text, contains('Recent log lines: none'));
    });

    test('includes the last app error without private data', () {
      final record = LastErrorRecord(
        time: DateTime.utc(2027, 1, 1, 12, 30),
        tag: 'playback',
        message:
            'Could not play https://music.test/stream?token=secret&u=lester',
      );
      final text = buildShareLogs(
        version: '2.0.18-jester12',
        buildNumber: '2231',
        platform: 'android',
        device: 'Pixel 8',
        osVersion: 'Android 15',
        log: '2027-01-01 [playback] first',
        lastError: record,
      );
      expect(text, contains('Last app error:'));
      expect(text, contains('[playback]'));
      expect(text, contains('token=***'));
      expect(text, contains('u=***'));
      expect(text, isNot(contains('secret')));
      expect(text, isNot(contains('lester')));
      expect(text, contains('Recent log lines (last 1 of 1):'));
    });
  });

  group('hostOsPrettyName', () {
    test('reads a quoted PRETTY_NAME', () {
      const content =
          'NAME="Linux Mint"\nPRETTY_NAME="Linux Mint 27"\nID=linuxmint\n';
      expect(hostOsPrettyName(content), 'Linux Mint 27');
    });

    test('reads a plain PRETTY_NAME', () {
      const content = 'NAME="Arch Linux"\nPRETTY_NAME=Arch Linux\n';
      expect(hostOsPrettyName(content), 'Arch Linux');
    });

    test('returns null when PRETTY_NAME is missing or empty', () {
      expect(hostOsPrettyName('NAME="Linux"\n'), isNull);
      expect(hostOsPrettyName('PRETTY_NAME=""\n'), isNull);
    });
  });
}
