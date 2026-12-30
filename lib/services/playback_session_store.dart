import 'package:hive_flutter/hive_flutter.dart';

import 'app_logger.dart';
import 'playback_state.dart';

/// Saves and loads the playback queues that can be resumed later.
class PlaybackSessionStore {
  Box? _box;
  Box? get box => _box;

  Future<List<SavedPlayback>> load() async {
    try {
      final box = _box ??= await Hive.openBox('PLAYBACK_STATE');
      final sessions = <SavedPlayback>[];
      final rawSessions = box.get('sessions');
      if (rawSessions is List) {
        for (final raw in rawSessions) {
          final saved = SavedPlayback.fromMap(raw);
          if (saved != null) sessions.add(saved);
        }
      }
      if (sessions.isEmpty) {
        final old = SavedPlayback.fromMap(box.get('session'));
        if (old != null) sessions.add(old);
      }
      return sessions;
    } catch (e, s) {
      AppLogger.error(
        'playback',
        'Could not load saved playback state',
        error: e,
        stackTrace: s,
      );
      return const [];
    }
  }

  Future<void> save(List<SavedPlayback> sessions) async {
    final box = _box;
    if (box == null) return;
    try {
      await box.put(
        'sessions',
        sessions.map((session) => session.toMap()).toList(),
      );
    } catch (e) {
      AppLogger.error('playback', 'Could not save playback state', error: e);
    }
  }

  Future<void> clear() async {
    try {
      await _box?.delete('sessions');
      await _box?.delete('session');
    } catch (e) {
      AppLogger.error('playback', 'Could not clear playback state', error: e);
    }
  }
}
