// ignore_for_file: experimental_member_use

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import 'youtube_clients.dart';

final YoutubeExplode ytExplode = YoutubeExplode();

final Map<String, ({AudioOnlyStreamInfo stream, DateTime time})>
_audioStreamCache = {};
final Map<String, Future<AudioOnlyStreamInfo>> _resolvingAudioStreams = {};

/// How many bytes of a song are fetched before playback starts.
const int prefetchPrefixBytes = 1024 * 1024;

/// How many prefetched songs are kept in memory.
const int maxPrefetchedSongs = 4;

/// How many resolved stream addresses are kept in memory.
const int maxCachedAudioStreams = 32;

/// First bytes of upcoming songs, keyed by song and quality.
final Map<String, List<int>> _prefetchedAudio = {};
final Map<String, Future<void>> _prefetchingAudio = {};

String _qualityKey(String quality) => quality == 'low' ? 'low' : 'high';

String _streamKey(String videoId, String quality) =>
    '$videoId:${_qualityKey(quality)}';

Future<AudioOnlyStreamInfo> resolveAudioStream(
  String videoId, {
  String quality = 'high',
}) {
  final key = _streamKey(videoId, quality);
  final cached = _audioStreamCache[key];
  if (cached != null &&
      DateTime.now().difference(cached.time) < const Duration(minutes: 30)) {
    return Future.value(cached.stream);
  }
  // Share one request when the player and the prefetch ask at the same time.
  final inFlight = _resolvingAudioStreams[key];
  if (inFlight != null) return inFlight;
  final future = _loadAudioStream(videoId, quality: quality, key: key);
  _resolvingAudioStreams[key] = future;
  return future.whenComplete(() {
    if (identical(_resolvingAudioStreams[key], future)) {
      _resolvingAudioStreams.remove(key);
    }
  });
}

Future<AudioOnlyStreamInfo> _loadAudioStream(
  String videoId, {
  required String quality,
  required String key,
}) async {
  // Some videos return 403 without the watch page, so keep this lookup.
  final manifest = await getAudioManifest(ytExplode, videoId);
  final supportedStreams = manifest.audioOnly.sortByBitrate();
  final audioStream = _qualityKey(quality) == 'low'
      ? supportedStreams.lastOrNull
      : supportedStreams.firstOrNull;

  if (audioStream == null) {
    throw Exception('No audio stream available for this video.');
  }
  _audioStreamCache[key] = (stream: audioStream, time: DateTime.now());
  while (_audioStreamCache.length > maxCachedAudioStreams) {
    String? oldestKey;
    DateTime? oldestTime;
    for (final entry in _audioStreamCache.entries) {
      if (oldestTime == null || entry.value.time.isBefore(oldestTime)) {
        oldestTime = entry.value.time;
        oldestKey = entry.key;
      }
    }
    if (oldestKey == null) break;
    _audioStreamCache.remove(oldestKey);
  }
  return audioStream;
}

/// Resolves the stream address and saves the first bytes of [videoId].
/// Errors are ignored; normal playback then fetches the song itself.
Future<void> prefetchAudioStream(
  String videoId, {
  String quality = 'high',
  int maxBytes = prefetchPrefixBytes,
}) async {
  final key = _streamKey(videoId, quality);
  if (_prefetchedAudio.containsKey(key)) return;
  final inFlight = _prefetchingAudio[key];
  if (inFlight != null) return inFlight;
  final future = _prefetchAudioUncached(videoId, quality, key, maxBytes);
  _prefetchingAudio[key] = future;
  try {
    await future;
  } finally {
    if (identical(_prefetchingAudio[key], future)) {
      _prefetchingAudio.remove(key);
    }
  }
}

Future<void> _prefetchAudioUncached(
  String videoId,
  String quality,
  String key,
  int maxBytes,
) async {
  try {
    final audioStream = await resolveAudioStream(videoId, quality: quality);
    final length = math.min(maxBytes, audioStream.size.totalBytes);
    if (length <= 0) return;
    final bytes = <int>[];
    await for (final chunk in streamAudioBytes(audioStream, 0, length)) {
      bytes.addAll(chunk);
      if (bytes.length >= length) break;
    }
    if (bytes.isEmpty) return;
    _prefetchedAudio.remove(key);
    _prefetchedAudio[key] = bytes.length > length
        ? bytes.sublist(0, length)
        : bytes;
    while (_prefetchedAudio.length > maxPrefetchedSongs) {
      _prefetchedAudio.remove(_prefetchedAudio.keys.first);
    }
  } catch (_) {
    // Prefetch is optional. Drop the failed address so playback resolves a
    // fresh one instead of retrying the same dead URL.
    invalidateAudioStream(videoId, quality: quality);
  }
}

/// Returns the saved bytes for the inclusive range [start]..[end], or null.
List<int>? slicePrefetchedBytes(List<int>? bytes, int start, int end) {
  if (bytes == null || bytes.isEmpty) return null;
  if (start < 0 || start >= bytes.length || end < start) return null;
  final last = math.min(end, bytes.length - 1);
  return bytes.sublist(start, last + 1);
}

/// Returns already fetched bytes of [videoId] for the range [start]..[end].
List<int>? prefetchedAudioSlice(
  String videoId,
  String quality,
  int start,
  int end,
) {
  return slicePrefetchedBytes(
    _prefetchedAudio[_streamKey(videoId, quality)],
    start,
    end,
  );
}

/// Forgets one resolved stream address and its prefetched bytes.
///
/// Returns true when an entry was removed. When [quality] is null, both high
/// and low quality entries are removed.
bool invalidateAudioStream(String videoId, {String? quality}) {
  final qualities = quality == null
      ? const ['high', 'low']
      : [_qualityKey(quality)];
  var removed = false;
  for (final item in qualities) {
    final key = _streamKey(videoId, item);
    if (_audioStreamCache.remove(key) != null) removed = true;
    if (_prefetchedAudio.remove(key) != null) removed = true;
  }
  return removed;
}

/// Forgets resolved stream addresses and prefetched bytes.
void clearAudioStreamCaches() {
  _audioStreamCache.clear();
  _prefetchedAudio.clear();
}

Stream<List<int>> _invalidateOnError(
  Stream<List<int>> stream,
  String videoId,
  String quality,
) async* {
  try {
    yield* stream;
  } catch (_) {
    invalidateAudioStream(videoId, quality: quality);
    rethrow;
  }
}

Future<String> resolveAudioUrl(
  String videoId, {
  String quality = 'high',
}) async {
  final audioStream = await resolveAudioStream(videoId, quality: quality);
  return audioStream.url.toString();
}

/// Reads exactly [end] - [start] bytes from a YouTube audio stream.
Stream<List<int>> streamAudioBytes(
  AudioOnlyStreamInfo audioStream,
  int start,
  int end,
) {
  return streamAudioRangeBytes(audioStream.url, start, end);
}

/// Reads bytes [start] to [end] from [url].
///
/// A server can ignore the Range header and send the full body with HTTP 200.
/// In that case skip the leading [start] bytes so the result still starts at
/// the requested offset. HTTP 206 bodies already start at [start].
@visibleForTesting
Stream<List<int>> streamAudioRangeBytes(Uri url, int start, int end) async* {
  if (end <= start) return;

  final client = http.Client();
  try {
    final request = http.Request('GET', url);
    request.headers['Range'] = 'bytes=$start-${end - 1}';
    final response = await client.send(request);
    if (response.statusCode != 200 && response.statusCode != 206) {
      throw Exception('YouTube returned HTTP ${response.statusCode}.');
    }

    var skip = response.statusCode == 200 ? start : 0;
    var remaining = end - start;
    await for (final chunk in response.stream) {
      if (remaining <= 0) break;
      var data = chunk;
      if (skip > 0) {
        if (data.length <= skip) {
          skip -= data.length;
          continue;
        }
        data = data.sublist(skip);
        skip = 0;
      }
      if (data.length <= remaining) {
        yield data;
        remaining -= data.length;
      } else {
        yield data.sublist(0, remaining);
        remaining = 0;
      }
    }
    if (remaining > 0) {
      throw Exception('YouTube stream ended $remaining bytes early.');
    }
  } finally {
    client.close();
  }
}

class YouTubeAudioSource extends StreamAudioSource {
  final String videoId;
  final String quality; // 'high' or 'low'

  YouTubeAudioSource({required this.videoId, required this.quality, super.tag});

  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    try {
      final audioStream = await resolveAudioStream(videoId, quality: quality);

      start ??= 0;
      end ??= (audioStream.isThrottled
          ? (end ?? (start + 10379935))
          : audioStream.size.totalBytes);
      if (end > audioStream.size.totalBytes) {
        end = audioStream.size.totalBytes;
      }

      final stream = _invalidateOnError(
        streamAudioBytes(audioStream, start, end),
        videoId,
        quality,
      );
      return StreamAudioResponse(
        sourceLength: audioStream.size.totalBytes,
        contentLength: end - start,
        offset: start,
        stream: stream,
        contentType: audioStream.codec.mimeType,
      );
    } catch (e) {
      invalidateAudioStream(videoId, quality: quality);
      throw Exception('Failed to load audio: $e');
    }
  }
}

/// A running local audio server. Call [close] to stop it and free its port.
class AudioStreamServer {
  AudioStreamServer._(this._server, this.url, this.path);

  final HttpServer _server;
  final Uri url;
  final String path;
  bool _closed = false;

  bool get isClosed => _closed;

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _server.close(force: true);
  }
}

/// Starts a generic HTTP server that listens for requests to stream YouTube audio.
///
/// Clients must pass 'id' and 'quality' as URL query parameters.
/// The server binds to a random available port.
/// Returns the running server. Close it when it is no longer needed.
Future<AudioStreamServer> createAudioStreamServer() async {
  // Bind to a random port (port 0) on the loopback interface.
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final random = math.Random.secure();
  final token = List.generate(
    24,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  // The token in the path stops other local apps and web pages from using
  // this server as a free YouTube audio proxy.
  final host = server.address.host;
  final port = server.port;
  final path = '/audio/$token';
  final url = Uri.parse('http://$host:$port$path');

  // Listen for requests and dispatch them to the handler.
  server.listen((request) => handleAudioRequest(request, expectedPath: path));

  debugPrint(
    'Local audio server started on http://$host:$port/audio with a private token.',
  );
  return AudioStreamServer._(server, url, path);
}

// ----------------------------------------------------------------------------
// HANDLER FUNCTION (Modified to read parameters from the request URI)
// ----------------------------------------------------------------------------

Stream<List<int>> _prefetchedThenRemote(
  List<int> prefetched,
  AudioOnlyStreamInfo audioStreamInfo,
  int start,
  int end,
) async* {
  yield prefetched;
  final nextStart = start + prefetched.length;
  if (nextStart <= end) {
    yield* streamAudioBytes(audioStreamInfo, nextStart, end + 1);
  }
}

Future<void> handleAudioRequest(
  HttpRequest request, {
  String expectedPath = '/audio',
}) async {
  final response = request.response;
  final isHead = request.method == 'HEAD';

  // 1. Check the path and extract parameters from URL query.
  // The server passes the path with its private token.
  if (request.uri.path != expectedPath) {
    response.statusCode = HttpStatus.notFound;
    response.write('404 Not Found');
    await response.close();
    return;
  }

  if (request.method != 'GET' && !isHead) {
    response.statusCode = HttpStatus.methodNotAllowed;
    await response.close();
    return;
  }

  final queryParams = request.uri.queryParameters;
  final videoId = queryParams['id'];
  final quality = queryParams['quality'] ?? 'high'; // Default to 'high'

  if (videoId == null || videoId.isEmpty) {
    response.statusCode = HttpStatus.badRequest;
    response.write('Missing required query parameter: id');
    await response.close();
    return;
  }

  debugPrint('Processing request for video ID: $videoId (Quality: $quality)');

  try {
    // 2. Get the audio stream
    final AudioOnlyStreamInfo audioStreamInfo;
    try {
      audioStreamInfo = await resolveAudioStream(videoId, quality: quality);
    } catch (_) {
      response.statusCode = HttpStatus.internalServerError;
      response.write('No audio stream available for video $videoId.');
      await response.close();
      return;
    }

    final totalLength = audioStreamInfo.size.totalBytes;
    final mimeType = audioStreamInfo.codec.mimeType;

    if (isHead) {
      response.statusCode = HttpStatus.ok;
      response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
      response.headers.contentType = ContentType.parse(mimeType);
      response.headers.contentLength = totalLength;
      await response.close();
      return;
    }

    // 3. Parse the client's 'Range' header (same logic)

    (int start, int end)? parseRange(String rangeHeader, int totalLength) {
      // Expected format: "bytes=start-end" or "bytes=start-"
      if (!rangeHeader.startsWith('bytes=')) return null;

      final parts = rangeHeader.substring(6).split('-');
      if (parts.length != 2) return null;

      final startStr = parts[0];
      final endStr = parts[1];

      final start = int.tryParse(startStr) ?? 0;

      // If end is missing (e.g., "bytes=1000-"), it means until the end of the file
      final end = endStr.isEmpty ? totalLength - 1 : int.tryParse(endStr);

      if (end == null ||
          end >= totalLength ||
          start >= totalLength ||
          start > end) {
        return null; // Invalid range or past the end of the file
      }

      return (start, end);
    }

    int start = 0;
    int end = totalLength - 1;
    bool isPartial = false;

    final rangeHeader = request.headers.value(HttpHeaders.rangeHeader);
    if (rangeHeader != null) {
      final range = parseRange(rangeHeader, totalLength);
      if (range != null) {
        start = range.$1;
        end = range.$2;
        isPartial = true;
      }
    }

    // 4. Use prefetched bytes first, then read the rest from YouTube.
    final prefetched = prefetchedAudioSlice(videoId, quality, start, end);
    final Stream<List<int>> stream;
    if (prefetched != null && prefetched.isNotEmpty) {
      stream = _prefetchedThenRemote(prefetched, audioStreamInfo, start, end);
    } else {
      stream = streamAudioBytes(audioStreamInfo, start, end + 1);
    }

    // 5. Set the HTTP headers and pipe the stream (same logic)
    final contentLength = end - start + 1;

    response.statusCode = isPartial ? HttpStatus.partialContent : HttpStatus.ok;
    response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
    response.headers.contentType = ContentType.parse(mimeType);
    response.headers.contentLength = contentLength;
    if (isPartial) {
      response.headers.set(
        HttpHeaders.contentRangeHeader,
        'bytes $start-$end/$totalLength',
      );
    }
    response.bufferOutput = false;

    await response.addStream(stream);

    await response.close();
    debugPrint(
      '[$videoId] Served ${isPartial ? 'partial' : 'full'} stream: bytes $start-$end',
    );
  } catch (e) {
    invalidateAudioStream(videoId, quality: quality);
    debugPrint('Error serving audio for ID $videoId: $e');
    try {
      response.statusCode = HttpStatus.internalServerError;
    } catch (_) {}
    try {
      await response.close();
    } catch (_) {}
  }
}
