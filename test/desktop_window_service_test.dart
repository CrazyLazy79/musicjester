import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/desktop_window_service.dart';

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
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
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
