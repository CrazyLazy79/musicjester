import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:hive_flutter/hive_flutter.dart';

import 'app_logger.dart';
import 'lastfm_queue.dart';
import 'network_status.dart';
import 'settings_manager.dart';

/// An error returned inside a Last.fm JSON response.
class LastFmApiException implements Exception {
  final int? code;
  final String message;

  const LastFmApiException({required this.code, required this.message});

  @override
  String toString() => 'Last.fm API error (${code ?? 'unknown'}): $message';
}

/// A Last.fm request that returned a non-200 HTTP status.
class LastFmHttpException implements Exception {
  final int statusCode;

  const LastFmHttpException(this.statusCode);

  @override
  String toString() => 'Last.fm request failed ($statusCode)';
}

class LastFmService {
  static const String _apiRoot = 'https://ws.audioscrobbler.com/2.0/';
  static const String pendingBoxName = 'LASTFM_PENDING';

  SettingsManager get _settings => GetIt.I<SettingsManager>();

  final LastFmQueue _queue;
  final ValueNotifier<int> pendingCount = ValueNotifier(0);
  StreamSubscription? _connectivitySub;
  Timer? _retryTimer;
  bool _flushing = false;
  bool _disposed = false;

  LastFmService._(this._queue);

  static Future<LastFmService> create() async {
    final box = await Hive.openBox(pendingBoxName);
    final raw = box.get('queue');
    final initial = raw is List
        ? raw
              .whereType<Map>()
              .map((entry) => Map<String, dynamic>.from(entry))
              .toList()
        : <Map<String, dynamic>>[];
    final queue = LastFmQueue(
      initial: initial,
      persist: (entries) async {
        await box.put('queue', entries);
      },
    );
    final service = LastFmService._(queue);
    service.pendingCount.value = queue.length;
    service._watchConnectivity();
    service._retryTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => unawaited(service.retryPending()),
    );
    unawaited(service.retryPending());
    return service;
  }

  void _watchConnectivity() {
    try {
      _connectivitySub = NetworkStatus.onReconnect.listen(
        (_) => unawaited(retryPending()),
      );
    } catch (e) {
      AppLogger.error('lastfm', 'Could not watch connectivity', error: e);
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _retryTimer?.cancel();
    await _connectivitySub?.cancel();
    pendingCount.dispose();
  }

  bool get isConfigured =>
      (_settings.lastFmApiKey?.isNotEmpty ?? false) &&
      (_settings.lastFmApiSecret?.isNotEmpty ?? false);

  bool get isConnected => _settings.lastFmConnected;

  int? get oldestPendingTimestamp => _queue.oldestTimestamp;

  static String signParams(Map<String, String> params, String secret) {
    final keys =
        params.keys
            .where(
              (key) => key != 'api_sig' && key != 'format' && key != 'callback',
            )
            .toList()
          ..sort();
    final buffer = StringBuffer();
    for (final key in keys) {
      buffer.write(key);
      buffer.write(params[key]);
    }
    buffer.write(secret);
    return md5.convert(utf8.encode(buffer.toString())).toString();
  }

  static Map<String, String> buildRequest({
    required Map<String, String> params,
    required String apiKey,
    required String apiSecret,
  }) {
    final signed = <String, String>{...params, 'api_key': apiKey};
    signed['api_sig'] = signParams(signed, apiSecret);
    signed['format'] = 'json';
    return signed;
  }

  static bool shouldScrobble({
    required int positionSeconds,
    int? durationSeconds,
  }) {
    final knownDuration = durationSeconds != null && durationSeconds > 0
        ? durationSeconds
        : null;
    if (knownDuration != null && knownDuration <= 30) return false;
    final half = knownDuration == null ? 240 : knownDuration ~/ 2;
    final threshold = half < 240 ? half : 240;
    return positionSeconds >= threshold;
  }

  static Map<String, String> scrobbleParams({
    required String artist,
    required String title,
    required String sessionKey,
    String? album,
    int? durationSeconds,
    DateTime? playedAt,
  }) {
    final timestamp =
        (playedAt ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
    return {
      'method': 'track.scrobble',
      'artist': artist,
      'track': title,
      'timestamp': timestamp.toString(),
      'sk': sessionKey,
      if (album != null && album.isNotEmpty) 'album': album,
      if (durationSeconds != null && durationSeconds > 0)
        'duration': durationSeconds.toString(),
    };
  }

  /// Builds signed request parameters for a queued scrobble entry.
  static Map<String, String>? pendingEntryParams(
    Map<String, dynamic> entry,
    String sessionKey,
  ) {
    final artist = entry['artist'];
    final title = entry['title'];
    final timestamp = entry['timestamp'];
    if (artist is! String || artist.isEmpty) return null;
    if (title is! String || title.isEmpty) return null;
    if (timestamp is! num) return null;
    final album = entry['album'];
    final duration = entry['duration'];
    return scrobbleParams(
      artist: artist,
      title: title,
      album: album is String ? album : null,
      durationSeconds: duration is num ? duration.toInt() : null,
      sessionKey: sessionKey,
      playedAt: DateTime.fromMillisecondsSinceEpoch(timestamp.toInt() * 1000),
    );
  }

  static bool isRetryableError(Object error) {
    if (error is IOException ||
        error is TimeoutException ||
        error is http.ClientException) {
      return true;
    }
    if (error is LastFmApiException) {
      // 8: operation failed, 11: service offline, 16: temporary error,
      // 29: rate limit.
      return const {8, 11, 16, 29}.contains(error.code);
    }
    if (error is LastFmHttpException) {
      return error.statusCode == 408 ||
          error.statusCode == 429 ||
          error.statusCode >= 500;
    }
    if (error is Exception) {
      final text = error.toString();
      if (text.contains('Last.fm request failed (5')) return true;
      if (text.contains('Last.fm request failed (429')) return true;
      if (text.contains('Last.fm request failed (408')) return true;
      final match = RegExp(
        r'Last\.fm API error \((8|11|16|29)\)',
      ).firstMatch(text);
      if (match != null) return true;
    }
    return false;
  }

  /// Tells if a failed queued entry should be removed instead of stopping
  /// the queue. Session or API key errors keep the whole queue. A permanent
  /// error for one entry removes only that entry.
  static bool shouldRemovePendingOnError(Object error) {
    if (error is LastFmApiException) {
      // 4: auth failed, 9: invalid session, 10: invalid API key,
      // 13: invalid signature, 26: suspended API key.
      if (const {4, 9, 10, 13, 26}.contains(error.code)) return false;
      return !isRetryableError(error);
    }
    return false;
  }

  /// Tells if a failed scrobble should be saved for a later retry.
  ///
  /// Session, network, and server errors can succeed later. A permanent error
  /// for this one track is dropped.
  static bool shouldQueueScrobbleOnError(Object error) =>
      !shouldRemovePendingOnError(error);

  /// Reads a Last.fm response body. Last.fm sends many errors as HTTP 200 with
  /// an `error` code in the JSON body. Keep that code so callers can tell
  /// temporary errors from permanent ones.
  static Map<String, dynamic> decodeLastFmResponse(
    int statusCode,
    String body,
  ) {
    if (statusCode != 200) {
      throw LastFmHttpException(statusCode);
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      throw const FormatException('Last.fm sent an unreadable response.');
    }
    if (decoded is! Map) {
      throw const FormatException('Last.fm sent an unreadable response.');
    }
    if (decoded['error'] != null) {
      final raw = decoded['error'];
      final code = raw is num ? raw.toInt() : int.tryParse('$raw');
      throw LastFmApiException(
        code: code,
        message: decoded['message']?.toString() ?? 'Last.fm error',
      );
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<Map<String, dynamic>> _call(Map<String, String> params) async {
    final signed = buildRequest(
      params: params,
      apiKey: _settings.lastFmApiKey!,
      apiSecret: _settings.lastFmApiSecret!,
    );

    final client = http.Client();
    final http.Response response;
    try {
      response = await client
          .post(Uri.parse(_apiRoot), body: signed)
          .timeout(const Duration(seconds: 10));
    } finally {
      client.close();
    }
    return decodeLastFmResponse(response.statusCode, response.body);
  }

  Future<String> getToken() async {
    final data = await _call({'method': 'auth.getToken'});
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) {
      throw Exception('Last.fm did not return a token');
    }
    return token;
  }

  Uri getAuthUri(String token) => Uri.https('www.last.fm', '/api/auth/', {
    'api_key': _settings.lastFmApiKey!,
    'token': token,
  });

  Future<void> createSession(String token) async {
    final data = await _call({'method': 'auth.getSession', 'token': token});
    final session = data['session'] as Map?;
    final key = session?['key'] as String?;
    if (session == null || key == null || key.isEmpty) {
      throw Exception('Last.fm did not return a session key');
    }
    _settings.setLastFmSession(
      sessionKey: key,
      username: session['name'] as String?,
    );
    unawaited(retryPending());
  }

  Future<void> disconnect() async {
    _settings.setLastFmSession();
  }

  void _updatePendingCount() {
    if (!_disposed) pendingCount.value = _queue.length;
  }

  Future<void> _queueScrobble({
    required String artist,
    required String title,
    String? album,
    int? durationSeconds,
    DateTime? playedAt,
  }) async {
    try {
      await _queue.add(
        artist: artist,
        title: title,
        album: album,
        durationSeconds: durationSeconds,
        playedAt: playedAt,
      );
    } catch (e) {
      AppLogger.error('lastfm', 'Could not save pending scrobble', error: e);
    }
    _updatePendingCount();
  }

  Future<void> updateNowPlaying({
    required String artist,
    required String title,
    String? album,
    int? durationSeconds,
  }) async {
    if (!isConnected) return;
    final params = <String, String>{
      'method': 'track.updateNowPlaying',
      'artist': artist,
      'track': title,
      'sk': _settings.lastFmSessionKey!,
    };
    if (album != null && album.isNotEmpty) params['album'] = album;
    if (durationSeconds != null && durationSeconds > 0) {
      params['duration'] = durationSeconds.toString();
    }
    try {
      await _call(params);
      if (pendingCount.value > 0) unawaited(retryPending());
    } catch (e) {
      // Scrobbling must never stop playback.
      AppLogger.error('lastfm', 'updateNowPlaying failed', error: e);
    }
  }

  Future<void> scrobble({
    required String artist,
    required String title,
    String? album,
    int? durationSeconds,
    DateTime? playedAt,
  }) async {
    if (!isConnected) return;
    final params = scrobbleParams(
      artist: artist,
      title: title,
      album: album,
      durationSeconds: durationSeconds,
      sessionKey: _settings.lastFmSessionKey!,
      playedAt: playedAt,
    );
    try {
      await _call(params);
      if (pendingCount.value > 0) unawaited(retryPending());
    } catch (e) {
      AppLogger.error('lastfm', 'scrobble failed', error: e);
      // Keep the scrobble unless Last.fm rejected this track for good.
      if (shouldQueueScrobbleOnError(e)) {
        await _queueScrobble(
          artist: artist,
          title: title,
          album: album,
          durationSeconds: durationSeconds,
          playedAt: playedAt,
        );
      }
    }
  }

  /// Uploads saved scrobbles. Stops at the first error so no saved scrobble
  /// is dropped when the session or network fails.
  Future<void> retryPending() async {
    if (_disposed || _queue.isEmpty || !isConnected || _flushing) return;
    _flushing = true;
    try {
      final sessionKey = _settings.lastFmSessionKey!;
      await _queue.flush((entry) async {
        final params = pendingEntryParams(entry, sessionKey);
        if (params == null) return true; // Drop a broken entry.
        try {
          await _call(params);
          return true;
        } catch (e) {
          AppLogger.error('lastfm', 'Queued scrobble failed', error: e);
          return shouldRemovePendingOnError(e);
        }
      });
    } catch (e) {
      AppLogger.error('lastfm', 'Could not update pending queue', error: e);
    } finally {
      _flushing = false;
      _updatePendingCount();
    }
  }

  Future<void> removeOldestPending() async {
    try {
      await _queue.removeOldest();
    } catch (e) {
      AppLogger.error('lastfm', 'Could not remove pending scrobble', error: e);
    }
    _updatePendingCount();
  }

  Future<void> clearPending() async {
    try {
      await _queue.clear();
    } catch (e) {
      AppLogger.error('lastfm', 'Could not clear pending queue', error: e);
    }
    _updatePendingCount();
  }
}
