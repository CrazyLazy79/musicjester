import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/yt_audio_stream.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<int> statusFor(Uri server, String path) async {
    final socket = await Socket.connect(server.host, server.port);
    socket.write(
      'GET $path HTTP/1.0\r\nHost: ${server.host}\r\n'
      'Connection: close\r\n\r\n',
    );
    await socket.flush();
    final response = await utf8.decoder.bind(socket).join();
    socket.destroy();
    final firstLine = response.split('\r\n').first;
    return int.parse(firstLine.split(' ')[1]);
  }

  test(
    'local audio server rejects requests without its private token',
    () async {
      final server = await createAudioStreamServer();
      addTearDown(server.close);
      final url = server.url;

      expect(await statusFor(url, '/audio?id=abc'), 404);
      expect(await statusFor(url, '/audio/wrong?id=abc'), 404);
      expect(await statusFor(url, '${url.path}?id='), 400);
    },
  );

  test('closing the local audio server frees its port', () async {
    final server = await createAudioStreamServer();
    final url = server.url;
    expect(server.isClosed, false);
    await server.close();
    await server.close();
    expect(server.isClosed, true);
    await expectLater(
      Socket.connect(url.host, url.port),
      throwsA(isA<SocketException>()),
    );
  });
}
