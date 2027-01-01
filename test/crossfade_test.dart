import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/crossfade.dart';

void main() {
  group('crossfade options', () {
    test('keeps valid values and turns off negative values', () {
      expect(normalizeCrossfadeSeconds(0), 0);
      expect(normalizeCrossfadeSeconds(-3), 0);
      expect(normalizeCrossfadeSeconds(4), 4);
      expect(normalizeCrossfadeSeconds(12), 12);
    });

    test('rounds unknown values to the nearest option', () {
      expect(normalizeCrossfadeSeconds(1), 2);
      expect(normalizeCrossfadeSeconds(5), 6);
      expect(normalizeCrossfadeSeconds(11), 12);
      expect(normalizeCrossfadeSeconds(13), 12);
      expect(normalizeCrossfadeSeconds(100), 12);
      expect(normalizeCrossfadeSeconds(9223372036854775807), 12);
    });
  });

  group('fadeVolume', () {
    const fade = Duration(seconds: 4);

    test('keeps full volume outside the fade zone', () {
      expect(
        fadeVolume(
          baseVolume: 0.8,
          remaining: const Duration(seconds: 10),
          fadeDuration: fade,
        ),
        0.8,
      );
      expect(
        fadeVolume(
          baseVolume: 0.8,
          remaining: const Duration(seconds: 4),
          fadeDuration: fade,
        ),
        0.8,
      );
    });

    test('goes down to zero at the end of the track', () {
      expect(
        fadeVolume(
          baseVolume: 0.8,
          remaining: const Duration(seconds: 2),
          fadeDuration: fade,
        ),
        0.4,
      );
      expect(
        fadeVolume(
          baseVolume: 0.8,
          remaining: Duration.zero,
          fadeDuration: fade,
        ),
        0,
      );
    });

    test('does nothing when crossfade is off', () {
      expect(
        fadeVolume(
          baseVolume: 0.6,
          remaining: const Duration(seconds: 1),
          fadeDuration: Duration.zero,
        ),
        0.6,
      );
    });
  });

  group('fadeInVolume', () {
    test('starts at zero and reaches the base volume', () {
      expect(fadeInVolume(baseVolume: 0.8, elapsedMs: 0, durationMs: 4000), 0);
      expect(
        fadeInVolume(baseVolume: 0.8, elapsedMs: 1000, durationMs: 4000),
        0.2,
      );
      expect(
        fadeInVolume(baseVolume: 0.8, elapsedMs: 4000, durationMs: 4000),
        0.8,
      );
      expect(
        fadeInVolume(baseVolume: 0.8, elapsedMs: 9000, durationMs: 4000),
        0.8,
      );
    });

    test('returns the base volume when there is no fade time', () {
      expect(fadeInVolume(baseVolume: 0.5, elapsedMs: 500, durationMs: 0), 0.5);
    });
  });
}
