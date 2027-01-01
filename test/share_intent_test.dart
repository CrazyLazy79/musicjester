import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/screens/shell/app_shell.dart';

void main() {
  test('parses a shared YouTube Music watch link', () {
    final target = parseSharedYouTubeTarget(
      'Listen: https://music.youtube.com/watch?v=abc123&feature=share',
    );
    expect(target?.videoId, 'abc123');
    expect(target?.playlistId, isNull);
  });

  test('parses a shared YouTube Music playlist link', () {
    final target = parseSharedYouTubeTarget(
      'https://music.youtube.com/playlist?list=PL123',
    );
    expect(target?.videoId, isNull);
    expect(target?.playlistId, 'PL123');
  });

  test('bare host link does not cause an invalid path access', () {
    expect(parseSharedYouTubeTarget('https://music.youtube.com/'), isNull);
    expect(parseSharedYouTubeTarget('https://music.youtube.com'), isNull);
  });

  test('ignores links from other sites', () {
    expect(parseSharedYouTubeTarget('https://example.com/watch?v=abc'), isNull);
  });

  test('ignores punctuation around shared links', () {
    expect(
      parseSharedYouTubeTarget(
        'Listen: https://music.youtube.com/watch?v=abc123.',
      )?.videoId,
      'abc123',
    );
    expect(
      parseSharedYouTubeTarget(
        'Try (https://music.youtube.com/playlist?list=PL123).',
      )?.playlistId,
      'PL123',
    );
    expect(
      parseSharedYouTubeTarget(
        '"https://music.youtube.com/watch?v=abc123"',
      )?.videoId,
      'abc123',
    );
  });
}
