import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/stream_client.dart';
import 'package:http/http.dart' as http;
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class _FakeHttpClient extends http.BaseClient {
  _FakeHttpClient(this.handler);

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
  handler;
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      handler(request);

  @override
  void close() {
    closed = true;
  }
}

http.StreamedResponse _response(
  http.BaseRequest request,
  Stream<List<int>> body, {
  int statusCode = 206,
}) {
  return http.StreamedResponse(body, statusCode, request: request);
}

void main() {
  final url = Uri.parse('https://example.test/audio');

  test('stops and fails after repeated short or empty responses', () async {
    var requests = 0;
    final fake = _FakeHttpClient((request) async {
      requests++;
      return _response(request, const Stream<List<int>>.empty());
    });
    final client = AudioStreamClient(
      httpClient: fake,
      retryDelay: Duration.zero,
      maxRetries: 2,
    );
    addTearDown(client.close);

    await expectLater(
      client.streamAudioRange(url, start: 0, end: 8).toList(),
      throwsA(
        predicate(
          (error) => error.toString().contains('ended early'),
          'short stream error',
        ),
      ),
    );
    expect(requests, 2);
  });

  test('passes a stream error to the consumer and does not loop', () async {
    var requests = 0;
    final fake = _FakeHttpClient((request) async {
      requests++;
      return _response(
        request,
        Stream<List<int>>.error(Exception('connection broke')),
      );
    });
    final client = AudioStreamClient(
      httpClient: fake,
      retryDelay: Duration.zero,
      maxRetries: 3,
    );
    addTearDown(client.close);

    await expectLater(
      client.streamAudioRange(url, start: 0, end: 8),
      emitsError(
        predicate(
          (error) => error.toString().contains('connection broke'),
          'stream error',
        ),
      ),
    );
    expect(requests, 1);
  });

  test('retries a send error only up to maxRetries', () async {
    var requests = 0;
    final fake = _FakeHttpClient((request) async {
      requests++;
      throw http.ClientException('network down');
    });
    final client = AudioStreamClient(
      httpClient: fake,
      retryDelay: Duration.zero,
      maxRetries: 2,
    );
    addTearDown(client.close);

    await expectLater(
      client.streamAudioRange(url, start: 0, end: 8).toList(),
      throwsA(isA<http.ClientException>()),
    );
    expect(requests, 2);
  });

  test('does not retry a fatal 4xx response', () async {
    var requests = 0;
    final fake = _FakeHttpClient((request) async {
      requests++;
      return _response(request, Stream.value([1]), statusCode: 403);
    });
    final client = AudioStreamClient(
      httpClient: fake,
      retryDelay: Duration.zero,
      maxRetries: 3,
    );
    addTearDown(client.close);

    await expectLater(
      client.streamAudioRange(url, start: 0, end: 2).toList(),
      throwsA(isA<Exception>()),
    );
    expect(requests, 1);
  });

  test('does not retry a rate limit response', () async {
    var requests = 0;
    final fake = _FakeHttpClient((request) async {
      requests++;
      return _response(request, Stream.value([1]), statusCode: 429);
    });
    final client = AudioStreamClient(
      httpClient: fake,
      retryDelay: Duration.zero,
      maxRetries: 3,
    );
    addTearDown(client.close);

    await expectLater(
      client.streamAudioRange(url, start: 0, end: 2).toList(),
      throwsA(isA<Exception>()),
    );
    expect(requests, 1);
  });

  test('treats a closed HTTP client as an error, not a clean end', () async {
    var requests = 0;
    final fake = _FakeHttpClient((request) async {
      requests++;
      throw HttpClientClosedException();
    });
    final client = AudioStreamClient(
      httpClient: fake,
      retryDelay: Duration.zero,
      maxRetries: 2,
    );
    addTearDown(client.close);

    await expectLater(
      client.streamAudioRange(url, start: 0, end: 4).toList(),
      throwsA(isA<Exception>()),
    );
    expect(requests, 2);
  });

  test('skips leading bytes when a 200 response ignores the range', () async {
    final ranges = <String?>[];
    final fake = _FakeHttpClient((request) async {
      ranges.add(request.url.queryParameters['range']);
      return _response(
        request,
        Stream.value([0, 1, 2, 3, 4, 5, 6, 7]),
        statusCode: 200,
      );
    });
    final client = AudioStreamClient(
      httpClient: fake,
      retryDelay: Duration.zero,
    );
    addTearDown(client.close);

    final chunks = await client
        .streamAudioRange(url, start: 2, end: 6)
        .toList();
    expect(chunks, [
      [2, 3, 4, 5],
    ]);
    expect(ranges, ['2-5']);
  });

  test('clamps bytes at the requested end', () async {
    final ranges = <String?>[];
    final fake = _FakeHttpClient((request) async {
      ranges.add(request.url.queryParameters['range']);
      return _response(request, Stream<List<int>>.value([1, 2, 3, 4, 5, 6]));
    });
    final client = AudioStreamClient(
      httpClient: fake,
      retryDelay: Duration.zero,
    );
    addTearDown(client.close);

    final chunks = await client
        .streamAudioRange(url, start: 0, end: 4)
        .toList();
    expect(chunks, [
      [1, 2, 3, 4],
    ]);
    expect(ranges, ['0-3']);
  });

  test('close marks the client closed and closes the HTTP client', () async {
    final fake = _FakeHttpClient((request) async {
      return _response(request, Stream<List<int>>.value([1]));
    });
    final client = AudioStreamClient(
      httpClient: fake,
      retryDelay: Duration.zero,
    );

    client.close();

    expect(client.isClosed, true);
    expect(fake.closed, true);
    await expectLater(
      client.streamAudioRange(url, start: 0, end: 1).toList(),
      throwsA(isA<Exception>()),
    );
  });
}
