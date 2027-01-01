import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/screens/settings/player/equalizer/cubit/equalizer_cubit.dart';
import 'package:gyawun/screens/settings/player/equalizer/cubit/equalizer_state.dart';
import 'package:gyawun/screens/settings/player/equalizer/cubit/loudness_cubit.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/settings_manager.dart';

class _FakeSettingsManager extends ChangeNotifier implements SettingsManager {
  @override
  bool equalizerEnabled = true;

  bool _loudnessEnabled = false;

  @override
  bool get loudnessEnabled => _loudnessEnabled;

  @override
  set loudnessEnabled(dynamic value) {
    _loudnessEnabled = value == true;
  }

  @override
  double loudnessTargetGain = 0.0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMediaPlayer extends ChangeNotifier implements MediaPlayer {
  double bandGain = 1.0;
  Completer<void>? bandGate;
  Completer<void>? parametersGate;
  Completer<void>? loudnessGate;
  final List<double> bandWrites = [];
  final List<double> loudnessWrites = [];
  bool closed = false;

  @override
  bool get supportsEqualizer => true;

  @override
  Future<Map> getEqualizerParameters() async {
    final snapshot = bandGain;
    final gate = parametersGate;
    if (gate != null) await gate.future;
    return {
      'minDecibels': -15.0,
      'maxDecibels': 15.0,
      'bands': [
        {'index': 0, 'centerFrequency': 60.0, 'gain': snapshot},
      ],
    };
  }

  @override
  Future<void> setEqualizerBandGain(int bandIndex, double gain) async {
    bandWrites.add(gain);
    final gate = bandGate;
    if (gate != null) await gate.future;
    if (closed) return;
    bandGain = gain;
  }

  @override
  Future<void> setEqualizerEnabled(bool value) async {}

  @override
  Future<void> setLoudnessEnabled(bool value) async {}

  @override
  Future<void> setLoudnessTargetGain(double value) async {
    loudnessWrites.add(value);
    final gate = loudnessGate;
    if (gate != null) await gate.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeSettingsManager settings;
  late _FakeMediaPlayer player;

  setUp(() async {
    await GetIt.I.reset();
    settings = _FakeSettingsManager();
    player = _FakeMediaPlayer();
    GetIt.I.registerSingleton<SettingsManager>(settings);
    GetIt.I.registerSingleton<MediaPlayer>(player);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  test('equalizer keeps the latest gain and coalesces writes', () async {
    final cubit = EqualizerCubit();
    addTearDown(cubit.close);
    await Future<void>.delayed(Duration.zero);
    final initial = cubit.state as EqualizerLoaded;
    expect(initial.bands.single['gain'], 1.0);

    player.bandGate = Completer<void>();
    final first = cubit.setBandGain(0, 2.0);
    cubit.setBandGain(0, 3.0);
    cubit.setBandGain(0, 4.0);

    expect((cubit.state as EqualizerLoaded).bands.single['gain'], 4.0);
    player.bandGate!.complete();
    await first;
    await Future<void>.delayed(Duration.zero);

    expect(player.bandWrites, [2.0, 4.0]);
    expect((cubit.state as EqualizerLoaded).bands.single['gain'], 4.0);
  });

  test(
    'equalizer does not emit after close while a write is pending',
    () async {
      final cubit = EqualizerCubit();
      await Future<void>.delayed(Duration.zero);
      player.bandGate = Completer<void>();

      final pending = cubit.setBandGain(0, 5.0);
      await cubit.close();
      player.bandGate!.complete();
      await pending;
      await Future<void>.delayed(Duration.zero);
    },
  );

  test('equalizer ignores a fetch that started before a gain change', () async {
    final cubit = EqualizerCubit();
    addTearDown(cubit.close);
    await Future<void>.delayed(Duration.zero);
    final gains = <double>[];
    final subscription = cubit.stream.listen((state) {
      if (state is EqualizerLoaded) {
        gains.add((state.bands.single['gain'] as num).toDouble());
      }
    });
    addTearDown(subscription.cancel);

    player.parametersGate = Completer<void>();
    final toggling = cubit.toggle(false);
    await Future<void>.delayed(Duration.zero);
    final gainFuture = cubit.setBandGain(0, 5.0);
    player.parametersGate!.complete();
    await toggling;
    await gainFuture;
    await Future<void>.delayed(Duration.zero);

    expect(gains, [5.0, 5.0]);
  });

  test('loudness keeps the latest gain and stops after close', () async {
    final cubit = LoudnessCubit();
    player.loudnessGate = Completer<void>();

    final first = cubit.setTargetGain(0.2);
    final second = cubit.setTargetGain(0.4);
    final third = cubit.setTargetGain(0.8);
    expect(cubit.state.targetGain, 0.8);

    player.loudnessGate!.complete();
    await Future.wait([first, second, third]);
    expect(player.loudnessWrites, [0.2, 0.8]);

    await cubit.close();
    await cubit.setTargetGain(0.1);
    await cubit.toggle(true);
    expect(cubit.state.targetGain, 0.8);
  });
}
