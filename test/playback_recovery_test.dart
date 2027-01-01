import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/playback_recovery.dart';

void main() {
  group('Playback reload', () {
    test(
      'stops the attempt when the player reports an error on the error stream',
      () async {
        // A failed load does not always finish. The error stream must end it.
        final errors = StreamController<Object>.broadcast();
        final neverFinishes = Completer<void>().future;
        final thrown = Exception('Failed to open stream');
        final reload = PlaybackRecovery.reloadOnce(
          load: () => neverFinishes,
          errors: errors.stream,
          isActive: () => true,
          lateErrorWindow: const Duration(milliseconds: 10),
        );
        scheduleMicrotask(() => errors.add(thrown));
        await expectLater(reload, throwsA(same(thrown)));
        await errors.close();
      },
      timeout: const Timeout(Duration(seconds: 2)),
    );

    test(
      'fails when an error arrives just after the load finishes',
      () async {
        final errors = StreamController<Object>.broadcast();
        final thrown = Exception('Late playback error');
        final reload = PlaybackRecovery.reloadOnce(
          load: () async {
            await Future<void>.delayed(const Duration(milliseconds: 10));
            scheduleMicrotask(() => errors.add(thrown));
          },
          errors: errors.stream,
          isActive: () => true,
          lateErrorWindow: const Duration(milliseconds: 200),
        );
        await expectLater(reload, throwsA(same(thrown)));
        await errors.close();
      },
    );

    test('recovers when the load finishes and no error arrives', () async {
      final errors = StreamController<Object>.broadcast();
      await PlaybackRecovery.reloadOnce(
        load: () async {},
        errors: errors.stream,
        isActive: () => true,
        lateErrorWindow: const Duration(milliseconds: 20),
      );
      await errors.close();
    });

    test('reports a load failure even without a stream error', () async {
      final errors = StreamController<Object>.broadcast();
      final failure = Exception('load failed');
      await expectLater(
        PlaybackRecovery.reloadOnce(
          load: () async => throw failure,
          errors: errors.stream,
          isActive: () => true,
          lateErrorWindow: const Duration(milliseconds: 20),
        ),
        throwsA(same(failure)),
      );
      await errors.close();
    });

    test('stops a hanging load when the playback session changes', () async {
      final errors = StreamController<Object>.broadcast();
      final neverFinishes = Completer<void>();
      var active = true;
      final reload = PlaybackRecovery.reloadOnce(
        load: () => neverFinishes.future,
        errors: errors.stream,
        isActive: () => active,
        lateErrorWindow: const Duration(milliseconds: 10),
        activeCheckInterval: const Duration(milliseconds: 10),
      );
      await Future<void>.delayed(const Duration(milliseconds: 25));
      active = false;
      await expectLater(reload, completes);
      await errors.close();
    }, timeout: const Timeout(Duration(seconds: 2)));

    test('ignores a late error when the session has changed', () async {
      final errors = StreamController<Object>.broadcast();
      var active = true;
      await PlaybackRecovery.reloadOnce(
        load: () async {
          active = false;
          scheduleMicrotask(() => errors.add(Exception('late error')));
        },
        errors: errors.stream,
        isActive: () => active,
        lateErrorWindow: const Duration(milliseconds: 30),
      );
      await errors.close();
    });
  });

  group('Playback retry loop', () {
    test('retries twice, asks, and stops when the user picks Stop', () async {
      final failedAttempts = <int>[];
      final delays = <int>[];
      var askCount = 0;
      var stoppedCount = 0;
      var pauseCount = 0;

      final outcome = await PlaybackRecovery.run(
        reload: () async => throw Exception('offline'),
        isActive: () => true,
        askAction: () async {
          askCount++;
          return RecoveryAction.stop;
        },
        onRetryFailed: (_, _, attempt) => failedAttempts.add(attempt),
        onStopped: () => stoppedCount++,
        pause: () => pauseCount++,
        delay: (attempt) {
          delays.add(attempt);
          return Duration.zero;
        },
      );

      expect(outcome, RecoveryOutcome.stopped);
      expect(failedAttempts, [1, 2]);
      expect(delays, [1, 2]);
      expect(askCount, 1);
      expect(stoppedCount, 1);
      expect(pauseCount, 1);
    });

    test('starts the retries again when the user picks Retry', () async {
      final failedAttempts = <int>[];
      var askCount = 0;
      var stoppedCount = 0;

      final outcome = await PlaybackRecovery.run(
        reload: () async => throw Exception('offline'),
        isActive: () => true,
        askAction: () async {
          askCount++;
          return askCount == 1 ? RecoveryAction.retry : RecoveryAction.stop;
        },
        onRetryFailed: (_, _, attempt) => failedAttempts.add(attempt),
        onStopped: () => stoppedCount++,
        delay: (_) => Duration.zero,
      );

      expect(outcome, RecoveryOutcome.stopped);
      expect(failedAttempts, [1, 2, 1, 2]);
      expect(askCount, 2);
      expect(stoppedCount, 1);
    });

    test('recovers when a retry succeeds', () async {
      var reloadCount = 0;
      final failedAttempts = <int>[];
      var askCount = 0;

      final outcome = await PlaybackRecovery.run(
        reload: () async {
          reloadCount++;
          if (reloadCount == 1) throw Exception('offline');
        },
        isActive: () => true,
        askAction: () async {
          askCount++;
          return RecoveryAction.stop;
        },
        onRetryFailed: (_, _, attempt) => failedAttempts.add(attempt),
        onStopped: () {},
        delay: (_) => Duration.zero,
      );

      expect(outcome, RecoveryOutcome.recovered);
      expect(reloadCount, 2);
      expect(failedAttempts, [1]);
      expect(askCount, 0);
    });

    test('stops retrying when the user starts another track', () async {
      var active = true;
      var reloadCount = 0;
      var askCount = 0;
      var stoppedCount = 0;

      final outcome = await PlaybackRecovery.run(
        reload: () async {
          reloadCount++;
          active = false;
          throw Exception('offline');
        },
        isActive: () => active,
        askAction: () async {
          askCount++;
          return RecoveryAction.stop;
        },
        onRetryFailed: (_, _, _) {},
        onStopped: () => stoppedCount++,
        delay: (_) => Duration.zero,
      );

      expect(outcome, RecoveryOutcome.cancelled);
      expect(reloadCount, 1);
      expect(askCount, 0);
      expect(stoppedCount, 0);
    });

    test('skips the dialog result when the session changes', () async {
      var active = true;
      var reloadCount = 0;
      var stoppedCount = 0;

      final outcome = await PlaybackRecovery.run(
        reload: () async {
          reloadCount++;
          throw Exception('offline');
        },
        isActive: () => active,
        askAction: () async {
          active = false;
          return RecoveryAction.retry;
        },
        onRetryFailed: (_, _, _) {},
        onStopped: () => stoppedCount++,
        delay: (_) => Duration.zero,
      );

      expect(outcome, RecoveryOutcome.cancelled);
      expect(reloadCount, 2);
      expect(stoppedCount, 0);
    });
  });

  group('Playback ended early', () {
    test('treats a track that stops far before its end as a failure', () {
      expect(
        playbackEndedEarly(
          const Duration(seconds: 6),
          const Duration(seconds: 43068),
        ),
        true,
      );
      expect(
        playbackEndedEarly(
          const Duration(minutes: 3, seconds: 40),
          const Duration(minutes: 11, seconds: 57),
        ),
        true,
      );
    });

    test('accepts a track that ends at its duration', () {
      expect(
        playbackEndedEarly(
          const Duration(minutes: 4, seconds: 29, milliseconds: 800),
          const Duration(minutes: 4, seconds: 30),
        ),
        false,
      );
      expect(
        playbackEndedEarly(
          const Duration(minutes: 4, seconds: 26),
          const Duration(minutes: 4, seconds: 30),
        ),
        false,
      );
    });

    test('ignores short tracks and unknown durations', () {
      expect(
        playbackEndedEarly(
          const Duration(seconds: 2),
          const Duration(seconds: 5),
        ),
        false,
      );
      expect(playbackEndedEarly(Duration.zero, Duration.zero), false);
      expect(
        playbackEndedEarly(const Duration(seconds: 1), Duration.zero),
        false,
      );
    });
  });
}
