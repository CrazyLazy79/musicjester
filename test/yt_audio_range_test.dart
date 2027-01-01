import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/yt_audio_stream.dart';

Future<List<int>> _collect(Stream<List<int>> stream) async {
  final bytes = <int>[];
  await for (final chunk in stream) {
    bytes.addAll(chunk);
  }
  return bytes;
}

void main() {
  late HttpServer server;
  late List<int> body;

  setUp(() async {
    body = List<int>.generate(20, (i) => i);
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final response = request.response;
      switch (request.uri.path) {
        case '/full':
          response.statusCode = HttpStatus.ok;
          response.add(body);
        case '/partial':
          response.statusCode = HttpStatus.partialContent;
          response.add(body.sublist(5, 10));
        case '/short':
          response.statusCode = HttpStatus.ok;
          response.add(body.sublist(0, 7));
      }
      await response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
  });

  Uri uri(String path) => Uri.parse('http://127.0.0.1:${server.port}$path');

  test(
    'skips leading bytes when a server ignores Range and sends HTTP 200',
    () async {
      final bytes = await _collect(streamAudioRangeBytes(uri('/full'), 5, 10));
      expect(bytes, [5, 6, 7, 8, 9]);
    },
  );

  test('reads HTTP 206 bytes from the requested offset', () async {
    final bytes = await _collect(streamAudioRangeBytes(uri('/partial'), 5, 10));
    expect(bytes, [5, 6, 7, 8, 9]);
  });

  test('reports an early end after skipping a short HTTP 200 body', () async {
    await expectLater(
      _collect(streamAudioRangeBytes(uri('/short'), 5, 10)),
      throwsA(
        predicate(
          (error) => error.toString().contains('ended 3 bytes early'),
          'reports the missing bytes',
        ),
      ),
    );
  });

  test('returns no bytes when the range is empty', () async {
    expect(await _collect(streamAudioRangeBytes(uri('/full'), 5, 5)), isEmpty);
  });
}
