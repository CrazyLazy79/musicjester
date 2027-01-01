import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/app_logger.dart';
import 'package:gyawun/services/last_error.dart';
import 'package:gyawun/services/secret_box.dart';

void main() {
  group('sanitizeLastErrorText', () {
    test('removes tokens, login values, emails and user folder names', () {
      const raw =
          'GET https://music.test/rest/stream.view?u=lester&t=abc123&s=salty'
          '&api_key=k1&client_id=cid&email=me%40example.com\n'
          'Authorization: Bearer abc.def\n'
          '"Authorization":"Basic b64secret"\n'
          '"cookie":"sid=cookiesecret; theme=dark"\n'
          'password=hunter2 client_secret=cs {"token":"tok"}\n'
          '{"password":"my hidden pass"}\n'
          'mail lester@example.com or https://user:pass@host.test/path\n'
          'file /home/lester/Music/song.mp3 and C:\\Users\\lester\\AppData\\x\n'
          'file:///C:/Users/lester/Music/song.mp3';

      final clean = sanitizeLastErrorText(raw);

      expect(clean, isNot(contains('lester')));
      expect(clean, isNot(contains('abc123')));
      expect(clean, isNot(contains('salty')));
      expect(clean, isNot(contains('k1')));
      expect(clean, isNot(contains('cid')));
      expect(clean, isNot(contains('me%40example.com')));
      expect(clean, isNot(contains('abc.def')));
      expect(clean, isNot(contains('b64secret')));
      expect(clean, isNot(contains('cookiesecret')));
      expect(clean, isNot(contains('theme=dark')));
      expect(clean, isNot(contains('hunter2')));
      expect(clean, isNot(contains('cs')));
      expect(clean, isNot(contains('"tok"')));
      expect(clean, isNot(contains('hidden pass')));
      expect(clean, isNot(contains('pass@')));
      expect(clean, contains('u=***'));
      expect(clean, contains('t=***'));
      expect(clean, contains('s=***'));
      expect(clean, contains('api_key=***'));
      expect(clean, contains('client_id=***'));
      expect(clean, contains('Authorization: ***'));
      expect(clean, contains('"Authorization":"***"'));
      expect(clean, contains('"cookie":"***"'));
      expect(clean, contains('password=***'));
      expect(clean, contains('client_secret=***'));
      expect(clean, contains('"token":"***"'));
      expect(clean, contains('{"password":"***"}'));
      expect(clean, contains('<email>'));
      expect(clean, contains('https://***@host.test/path'));
      expect(clean, contains('/home/<user>/Music/song.mp3'));
      expect(clean, contains(r'C:\Users\<user>\AppData\x'));
      expect(clean, contains('file:///C:/Users/<user>/Music/song.mp3'));
      expect(clean, contains('music.test'));
    });

    test('keeps plain error text and has a length limit', () {
      expect(
        sanitizeLastErrorText('Could not load page'),
        'Could not load page',
      );
      final long = 'x' * (maxLastErrorChars + 500);
      final clean = sanitizeLastErrorText(long);
      expect(clean.length, lessThanOrEqualTo(maxLastErrorChars + 1));
      expect(clean.endsWith('…'), isTrue);
    });

    test('redactSecrets also hides the newer query keys', () {
      const text = 'https://host.test/x?client_id=abc&u=lester&key=k2&id=1';
      expect(
        redactSecrets(text),
        'https://host.test/x?client_id=***&u=lester&key=***&id=1',
      );
    });
  });

  group('LastErrorRecord', () {
    test('sanitizes text and round trips through JSON', () {
      final time = DateTime.utc(2027, 1, 1, 12, 30);
      final record = LastErrorRecord(
        time: time,
        tag: 'playback',
        message: 'Could not play https://music.test/a?token=secret',
      );

      expect(record.message, 'Could not play https://music.test/a?token=***');
      expect(record.summary, contains('token=***'));
      expect(record.shareLine, contains('[playback]'));
      expect(record.shareLine, contains('token=***'));
      expect(record.formattedTime, matches(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$'));

      final decoded = LastErrorRecord.decode(record.encode());
      expect(decoded, isNotNull);
      expect(decoded!.time, time);
      expect(decoded.tag, 'playback');
      expect(decoded.message, record.message);
    });

    test('returns null for broken or private-only records', () {
      expect(LastErrorRecord.decode('not json'), isNull);
      expect(LastErrorRecord.decode('{"time": 12}'), isNull);
      expect(
        LastErrorRecord.decode(
          '{"time":"2027-01-01T12:00:00Z","tag":"app","message":"   "}',
        ),
        isNull,
      );
    });

    test('summary uses one line and is limited in length', () {
      final record = LastErrorRecord(
        time: DateTime.utc(2027, 1, 1),
        tag: 'app',
        message: 'first line\n${'x' * 300}',
      );
      expect(record.summary, startsWith('first line '));
      expect(record.summary.contains('\n'), isFalse);
      expect(record.summary.length, lessThanOrEqualTo(180));
    });
  });

  group('LastErrorStore', () {
    late Directory temp;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('mj_last_error_test');
    });

    tearDown(() async {
      if (await temp.exists()) await temp.delete(recursive: true);
    });

    test('writes, reads and clears the last error', () async {
      final file = File('${temp.path}/nested/last-error.json');
      final store = LastErrorStore(file);
      expect(await store.read(), isNull);

      final record = LastErrorRecord(
        time: DateTime.utc(2027, 1, 1, 12),
        tag: 'stream',
        message: 'Could not start stream?token=secret',
      );
      store.writeSync(record);

      final loaded = await store.read();
      expect(loaded, isNotNull);
      expect(loaded!.tag, 'stream');
      expect(loaded.message, 'Could not start stream?token=***');
      expect(await file.readAsString(), isNot(contains('secret')));

      await store.clear();
      expect(await store.read(), isNull);
    });

    test('returns null for a damaged file', () async {
      final file = File('${temp.path}/last-error.json');
      await file.writeAsString('{broken');
      final store = LastErrorStore(file);
      expect(await store.read(), isNull);
    });

    test('AppLogger.error saves the cleaned last error', () async {
      final file = File('${temp.path}/last-error.json');
      final store = LastErrorStore(file);
      AppLogger.setLastErrorStoreForTesting(store);
      addTearDown(() => AppLogger.setLastErrorStoreForTesting(null));

      AppLogger.error(
        'playback',
        'Play failed',
        error: 'GET https://music.test/stream?token=secret',
      );

      final record = await AppLogger.readLastError();
      expect(record, isNotNull);
      expect(record!.tag, 'playback');
      expect(record.message, contains('token=***'));
      expect(record.message, isNot(contains('secret')));
      expect(await file.readAsString(), isNot(contains('secret')));

      await AppLogger.clear();
      expect(await AppLogger.readLastError(), isNull);
      expect(await file.exists(), isFalse);
    });

    test('AppLogger.init writes logs and clears the last error', () async {
      await AppLogger.initForTesting(temp);

      AppLogger.info('app', 'started');
      AppLogger.error(
        'playback',
        'Could not play',
        error: 'https://music.test/stream?token=secret',
      );

      final log = await AppLogger.read();
      expect(log, contains('started'));
      expect(log, contains('token=***'));
      expect(log, isNot(contains('secret')));
      final record = await AppLogger.readLastError();
      expect(record, isNotNull);
      expect(record!.message, contains('token=***'));
      final lastErrorFile = File('${temp.path}/logs/last-error.json');
      expect(await lastErrorFile.exists(), isTrue);
      expect(await lastErrorFile.readAsString(), isNot(contains('secret')));

      await AppLogger.clear();
      expect(await AppLogger.read(), isEmpty);
      expect(await AppLogger.readLastError(), isNull);
      expect(await lastErrorFile.exists(), isFalse);
    });
  });
}
