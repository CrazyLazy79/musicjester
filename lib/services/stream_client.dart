import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class AudioStreamClient {
  final http.Client _httpClient;
  final Duration retryDelay;
  final int maxRetries;
  bool _closed = false;

  AudioStreamClient({
    http.Client? httpClient,
    this.retryDelay = const Duration(milliseconds: 500),
    this.maxRetries = 5,
  }) : _httpClient = httpClient ?? http.Client();

  bool get isClosed => _closed;

  static const Map<String, String> _defaultHeaders = {
    'user-agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/93.0.4577.63 Safari/537.36',
    'cookie': 'CONSENT=YES+cb',
    'accept':
        'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,image/apng,*/*;q=0.8,application/signed-exchange;v=b3;q=0.9',
    'accept-language': 'en-US,en;q=0.9',
    'sec-fetch-dest': 'document',
    'sec-fetch-mode': 'navigate',
    'sec-fetch-site': 'none',
    'sec-fetch-user': '?1',
    'sec-gpc': '1',
    'upgrade-insecure-requests': '1',
  };

  Stream<List<int>> getAudioStream(
    StreamInfo streamInfo, {
    required int start,
    required int end,
  }) => streamAudioRange(streamInfo.url, start: start, end: end);

  /// Reads bytes in the half-open range [start]..[end] from [url].
  ///
  /// Kept public so range reads can be tested without a live YouTube page.
  Stream<List<int>> streamAudioRange(
    Uri url, {
    required int start,
    required int end,
  }) => _getStream(url, start: start, end: end);

  Stream<List<int>> _getStream(
    Uri sourceUrl, {
    required int start,
    required int end,
  }) async* {
    if (end <= start) return;
    var url = sourceUrl;
    var bytesCount = start;
    var failures = 0;

    while (bytesCount < end) {
      http.StreamedResponse response;
      try {
        if (_closed) {
          throw http.ClientException('Audio stream client is closed.');
        }
        final from = bytesCount;
        final to = end - 1;

        late final http.Request request;
        if (url.queryParameters['c'] == 'ANDROID') {
          request = http.Request('get', url);
          request.headers['Range'] = 'bytes=$from-$to';
        } else {
          url = url.replace(
            queryParameters: {...url.queryParameters, 'range': '$from-$to'},
          );
          request = http.Request('get', url);
        }
        response = await send(request);
        _validateResponse(response, response.statusCode);
      } on Exception catch (e) {
        if (_closed) rethrow;
        // Fatal errors and rate limits should reach the caller at once.
        if (e is FatalFailureException ||
            e is RequestLimitExceededException) {
          rethrow;
        }
        failures++;
        if (failures >= maxRetries) rethrow;
        await Future<void>.delayed(retryDelay);
        continue;
      }

      var receivedThisResponse = 0;
      // A server may ignore the Range header and send the whole file. Skip
      // the bytes before the current position so resume stays in sync.
      var skip = response.statusCode == 200 && bytesCount > 0
          ? bytesCount
          : 0;
      // Stream errors are not swallowed. They propagate to the consumer so the
      // download manager can retry from the bytes it has already saved.
      await for (final chunk in response.stream) {
        if (_closed) {
          throw http.ClientException('Audio stream client is closed.');
        }
        if (chunk.isEmpty) continue;
        var data = chunk;
        if (skip > 0) {
          if (data.length <= skip) {
            skip -= data.length;
            continue;
          }
          data = data.sublist(skip);
          skip = 0;
        }
        final remaining = end - bytesCount;
        if (remaining <= 0) break;
        final accepted = data.length <= remaining
            ? data
            : data.sublist(0, remaining);
        bytesCount += accepted.length;
        receivedThisResponse += accepted.length;
        yield accepted;
        if (bytesCount >= end) break;
      }
      if (bytesCount >= end) break;

      // A server that returns 200/206 with a short or empty body must use the
      // same retry budget as a send error. Otherwise the loop would repeat the
      // same request forever.
      failures++;
      if (failures >= maxRetries) {
        throw Exception(
          'Audio stream ended early at $bytesCount of $end bytes.',
        );
      }
      if (receivedThisResponse == 0) {
        await Future<void>.delayed(retryDelay);
      }
    }
  }

  void _validateResponse(http.BaseResponse response, int statusCode) {
    final request = response.request;
    if (request == null) {
      throw StateError('HTTP response has no request.');
    }

    if (request.url.host.endsWith('.google.com') &&
        request.url.path.startsWith('/sorry/')) {
      throw RequestLimitExceededException.httpRequest(response);
    }

    if (statusCode >= 500) {
      throw TransientFailureException.httpRequest(response);
    }

    if (statusCode == 429) {
      throw RequestLimitExceededException.httpRequest(response);
    }

    if (statusCode >= 400) {
      throw FatalFailureException.httpRequest(response);
    }
  }

  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (_closed) {
      throw http.ClientException('Audio stream client is closed.');
    }
    // Apply default headers if they are not already present.
    _defaultHeaders.forEach((key, value) {
      if (request.headers[key] == null) {
        request.headers[key] = _defaultHeaders[key]!;
      }
    });
    return _httpClient.send(request);
  }

  /// Stops active requests and releases the HTTP client.
  void close() {
    if (_closed) return;
    _closed = true;
    _httpClient.close();
  }
}
