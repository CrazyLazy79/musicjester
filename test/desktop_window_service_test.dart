import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/desktop_window_service.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:just_audio/just_audio.dart';

class _FakeAudioSource implements IndexedAudioSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAudioPlayer implements AudioPlayer {
  final List<IndexedAudioSource> _sequence = [];

  @override
  List<IndexedAudioSource> get sequence => _sequence;

  void addSong() => _sequence.add(_FakeAudioSource());

  @override
  Future<void> stop() async => _sequence.clear();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMediaPlayer extends ChangeNotifier implements MediaPlayer {
  int toggles = 0;
  final _FakeAudioPlayer _player = _FakeAudioPlayer();

  @override
  final ValueNotifier<ButtonState> buttonState = ValueNotifier(
    ButtonState.paused,
  );

  @override
  AudioPlayer get player => _player;

  @override
  Future<void> togglePlayPause() async {
    toggles++;
  }

  void addSong() {
    _player.addSong();
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(DesktopWindowService.windowChannelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'setMiniMode') return call.arguments as bool;
      if (call.method == 'setMediaKeysEnabled') return true;
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    messenger.setMockMethodCallHandler(
      const MethodChannel(DesktopWindowService.mediaKeysChannelName),
      null,
    );
  });

  test(
    'setMiniMode calls the native window channel and updates state',
    () async {
      final service = DesktopWindowService(supported: true);

      expect(await service.setMiniMode(true), true);
      expect(calls.single.method, 'setMiniMode');
      expect(calls.single.arguments, true);
      expect(service.miniMode.value, true);

      expect(await service.toggleMiniMode(), true);
      expect(calls.last.arguments, false);
      expect(service.miniMode.value, false);
    },
  );

  test('unsupported platforms do not call the native channel', () async {
    final service = DesktopWindowService(supported: false);

    expect(await service.setMiniMode(true), false);
    expect(calls, isEmpty);
    expect(service.miniMode.value, false);
  });

  test('playPause media key uses the safe player toggle', () async {
    final player = _FakeMediaPlayer();
    final service = DesktopWindowService(supported: true);

    await service.handleMediaKey('playPause', player);
    expect(player.toggles, 1);

    await service.handleMediaKey('playPause', null);
    expect(player.toggles, 1);
  });

  test('media keys are requested only while a queue is active', () async {
    final player = _FakeMediaPlayer();
    final service = DesktopWindowService(supported: true)..init(player: player);
    await Future<void>.delayed(Duration.zero);
    expect(
      calls.where((call) => call.method == 'setMediaKeysEnabled'),
      isEmpty,
    );

    player.addSong();
    await Future<void>.delayed(Duration.zero);
    var keysCalls = calls
        .where((call) => call.method == 'setMediaKeysEnabled')
        .toList();
    expect(keysCalls, hasLength(1));
    expect(keysCalls.single.arguments, true);

    await service.handleMediaKey('stop', player);
    await Future<void>.delayed(Duration.zero);
    keysCalls = calls
        .where((call) => call.method == 'setMediaKeysEnabled')
        .toList();
    expect(keysCalls, hasLength(2));
    expect(keysCalls.last.arguments, false);
  });

  test('native miniModeChanged updates the Dart state', () async {
    final service = DesktopWindowService(supported: true)..init();
    const codec = StandardMethodCodec();

    await messenger.handlePlatformMessage(
      DesktopWindowService.windowChannelName,
      codec.encodeMethodCall(const MethodCall('miniModeChanged', true)),
      (_) {},
    );
    expect(service.miniMode.value, true);

    await messenger.handlePlatformMessage(
      DesktopWindowService.windowChannelName,
      codec.encodeMethodCall(const MethodCall('miniModeChanged', false)),
      (_) {},
    );
    expect(service.miniMode.value, false);
  });
}
