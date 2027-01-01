import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/download_utils.dart';

void main() {
  test('accepts normal download IDs and rejects path characters', () {
    expect(isSafeDownloadId('abc_DEF-123'), true);
    for (final bad in <Object?>[
      '',
      ' ',
      '../song',
      'a/b',
      r'a\b',
      'a:b',
      '.',
      '..',
      'song.',
      'song ',
      'bad\nname',
      42,
      null,
    ]) {
      expect(isSafeDownloadId(bad), false, reason: '$bad');
    }
  });

  test('part paths stay inside the .partials folder', () {
    final path = safePartialPath('/music', 'song-1');
    expect(path, isNotNull);
    expect(path, endsWith('.partials/song-1.part'));

    expect(safePartialPath('/music', '../../outside'), isNull);
    expect(safePartialPath('/music', '../outside'), isNull);
    expect(safePartialPath('/music', 'a/b'), isNull);
    expect(safePartialPath('/music', r'a\b'), isNull);
  });
}
