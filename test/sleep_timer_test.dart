import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/sleep_timer.dart';

void main() {
  Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

  SleepTimer makeTimer({
    required double Function() readVolume,
    required Future<void> Function(double) setVolume,
    required Future<void> Function() pause,
    void Function()? onTick,
  }) {
    return SleepTimer(
      readVolume: readVolume,
      setVolume: setVolume,
      pause: pause,
      onTick: onTick,
      tick: const Duration(milliseconds: 5),
    );
  }

  test('fades the volume in the last 10 seconds and pauses at the end', () async {
    var volume = 0.8;
    final volumes = <double>[];
    var paused = false;
    final timer = makeTimer(
      readVolume: () => volume,
      setVolume: (value) async {
        volume = value;
        volumes.add(value);
      },
      pause: () async => paused = true,
    );
    timer.start(const Duration(seconds: 16));
    expect(timer.duration.value, const Duration(seconds: 16));

    await wait(12);
    expect(volumes, isEmpty, reason: 'no fade before the last 10 seconds');
    expect(paused, false);

    await wait(160);
    expect(volumes, isNotEmpty);
    expect(volumes.last, lessThanOrEqualTo(0.8));
    expect(paused, true);
    expect(timer.duration.value, isNull);
    expect(volume, 0.8, reason: 'volume is restored when the timer ends');
    timer.cancel();
  });

  test('cancel stops the countdown and restores the volume', () async {
    var volume = 1.0;
    var paused = false;
    final timer = makeTimer(
      readVolume: () => volume,
      setVolume: (value) async => volume = value,
      pause: () async => paused = true,
    );
    timer.start(const Duration(seconds: 30));
    await wait(120);
    expect(volume, lessThan(1.0));
    timer.cancel();
    expect(timer.duration.value, isNull);
    expect(volume, 1.0);
    await wait(80);
    expect(paused, false);
  });

  test('a zero or negative timer only cancels', () async {
    var volume = 0.5;
    var ticks = 0;
    final timer = makeTimer(
      readVolume: () => volume,
      setVolume: (value) async => volume = value,
      pause: () async {},
      onTick: () => ticks++,
    );
    timer.start(const Duration(seconds: 5));
    timer.start(Duration.zero);
    expect(timer.duration.value, isNull);
    expect(volume, 0.5);
    final before = ticks;
    await wait(40);
    expect(ticks, before);
    expect(volume, 0.5);
  });
}
