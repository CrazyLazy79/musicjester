import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/share_logs.dart';

void main() {
  group('buildShareLogs', () {
    test('includes the app version, device info and log lines', () {
      final text = buildShareLogs(
        version: '2.0.18-jester7',
        buildNumber: '2226',
        platform: 'android',
        osVersion: 'Android 15',
        log: '2026-12-30 [playback] first\n2026-12-30 [playback] second\n',
      );
      expect(text, contains('Music Jester 2.0.18-jester7'));
      expect(text, contains('Build: 2226'));
      expect(text, contains('Platform: android'));
      expect(text, contains('OS: Android 15'));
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
        osVersion: 'Linux',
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
        osVersion: 'Android',
        log: '\n  \n',
      );
      expect(text, contains('Recent log lines: none'));
    });
  });
}
