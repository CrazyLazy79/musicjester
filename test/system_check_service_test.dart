import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/system_check_service.dart';
import 'package:gyawun/services/yt_audio_stream.dart';

class _FakeAudioStreamServer implements AudioStreamServer {
  _FakeAudioStreamServer(this.url);

  @override
  final Uri url;

  @override
  bool get isClosed => false;

  @override
  String get path => url.path;

  @override
  Future<void> close() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const token = 'very-private-token';

  Future<void> registerServer(int port) async {
    await GetIt.I.reset();
    addTearDown(GetIt.I.reset);
    GetIt.I.registerSingleton<AudioStreamServer>(
      _FakeAudioStreamServer(Uri.parse('http://127.0.0.1:$port/audio/$token')),
    );
  }

  test('stream server success reports the port without the token', () async {
    await registerServer(45678);

    final result = await SystemCheckService.checkStreamServer(
      probe: (_) async {},
    );

    expect(result.ok, isTrue);
    expect(result.detail, contains('45678'));
    expect(result.detail, isNot(contains(token)));
  });

  test('stream server failure does not show the private token', () async {
    await registerServer(45679);

    final result = await SystemCheckService.checkStreamServer(
      probe: (_) async {
        throw const SocketException('refused');
      },
    );

    expect(result.ok, isFalse);
    expect(result.detail, contains('127.0.0.1:45679'));
    expect(result.detail, isNot(contains(token)));
  });
}
