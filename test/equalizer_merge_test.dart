import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/media_player.dart';

void main() {
  test('stored equalizer bands fit the device layout', () {
    final device = {
      'minDecibels': -15.0,
      'maxDecibels': 15.0,
      'bands': [
        {'index': 0, 'centerFrequency': 60.0, 'gain': 0.0},
        {'index': 1, 'centerFrequency': 230.0, 'gain': 0.0},
        {'index': 2, 'centerFrequency': 910.0, 'gain': 0.0},
      ],
    };
    final stored = {
      'bands': [
        {'index': 0, 'gain': 2.0},
        {'index': 1, 'gain': 99.0},
      ],
    };

    final merged = mergeEqualizerParameters(device, stored);
    final bands = merged['bands'] as List;

    expect(bands.length, 3);
    expect(bands[0]['gain'], 2.0);
    expect(bands[1]['gain'], 15.0);
    expect(bands[2]['gain'], 0.0);
    expect(bands[0]['centerFrequency'], 60.0);
  });

  test('only matches a device with the same frequencies and range', () {
    final device = {
      'minDecibels': -15.0,
      'maxDecibels': 15.0,
      'bands': [
        {'index': 0, 'centerFrequency': 60.0, 'gain': 0.0},
        {'index': 1, 'centerFrequency': 230.0, 'gain': 0.0},
      ],
    };
    expect(equalizerMatchesDevice(device, device), isTrue);

    final movedFrequencies = {
      ...device,
      'bands': [
        {'index': 0, 'centerFrequency': 80.0, 'gain': 0.0},
        {'index': 1, 'centerFrequency': 300.0, 'gain': 0.0},
      ],
    };
    expect(equalizerMatchesDevice(movedFrequencies, device), isFalse);
    expect(
      equalizerMatchesDevice({...device, 'maxDecibels': 12.0}, device),
      isFalse,
    );
    expect(
      equalizerMatchesDevice({
        'minDecibels': -15.0,
        'maxDecibels': 15.0,
        'bands': [
          {'index': 0, 'gain': 1.0},
          {'index': 1, 'gain': 2.0},
        ],
      }, device),
      isFalse,
    );
  });
}
