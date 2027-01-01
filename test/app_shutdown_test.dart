import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/app_shutdown.dart';

void main() {
  test('keeps closing later services when one close fails', () async {
    final closed = <String>[];
    String? failedName;
    Object? failedError;
    final shutdown = AppShutdown(
      [
        ('first', () => closed.add('first')),
        ('broken', () async => throw StateError('close failed')),
        ('last', () async => closed.add('last')),
      ],
      onError: (name, error, stackTrace) {
        failedName = name;
        failedError = error;
      },
    );

    await shutdown.close();

    expect(closed, ['first', 'last']);
    expect(failedName, 'broken');
    expect(failedError, isA<StateError>());
  });

  test('a second shutdown call does not run close actions again', () async {
    final gate = Completer<void>();
    var closes = 0;
    final shutdown = AppShutdown([
      (
        'slow',
        () async {
          closes++;
          await gate.future;
        },
      ),
    ]);

    final first = shutdown.close();
    final second = shutdown.close();
    await Future<void>.delayed(Duration.zero);
    expect(closes, 1);

    gate.complete();
    await Future.wait([first, second]);
    await shutdown.close();

    expect(closes, 1);
  });
}
