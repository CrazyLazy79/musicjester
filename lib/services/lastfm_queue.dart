/// Persistent queue for Last.fm scrobbles that failed to upload.
class LastFmQueue {
  static const int maxEntries = 500;

  final Future<void> Function(List<Map<String, dynamic>> entries) _persist;
  final List<Map<String, dynamic>> _entries;
  Future<void> _persistChain = Future.value();

  LastFmQueue({
    List<Map<String, dynamic>>? initial,
    required Future<void> Function(List<Map<String, dynamic>> entries) persist,
  }) : _persist = persist,
       _entries = [
         if (initial != null)
           ...initial.map((entry) => Map<String, dynamic>.from(entry)),
       ];

  int get length => _entries.length;

  bool get isEmpty => _entries.isEmpty;

  int? get oldestTimestamp {
    if (_entries.isEmpty) return null;
    final value = _entries.first['timestamp'];
    return value is num ? value.toInt() : null;
  }

  List<Map<String, dynamic>> get entries =>
      List.unmodifiable(_entries.map(Map<String, dynamic>.from));

  Future<void> add({
    required String artist,
    required String title,
    String? album,
    int? durationSeconds,
    DateTime? playedAt,
  }) async {
    final timestamp =
        (playedAt ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
    if (_entries.any(
      (entry) =>
          entry['timestamp'] == timestamp &&
          entry['artist'] == artist &&
          entry['title'] == title,
    )) {
      return; // Already saved or sent.
    }
    _entries.add({
      'artist': artist,
      'title': title,
      if (album != null && album.isNotEmpty) 'album': album,
      if (durationSeconds != null && durationSeconds > 0)
        'duration': durationSeconds,
      'timestamp': timestamp,
    });
    if (_entries.length > maxEntries) {
      _entries.removeRange(0, _entries.length - maxEntries);
    }
    await _save();
  }

  Future<void> clear() async {
    _entries.clear();
    await _save();
  }

  Future<bool> removeOldest() async {
    if (_entries.isEmpty) return false;
    _entries.removeAt(0);
    await _save();
    return true;
  }

  /// Sends entries in order. Stops when [send] returns false.
  /// Entries that [send] returns true for are removed from the queue.
  Future<int> flush(Future<bool> Function(Map<String, dynamic>) send) async {
    var sent = 0;
    while (_entries.isNotEmpty) {
      final entry = _entries.first;
      final ok = await send(entry);
      if (!ok) break;
      // The queue can change while send awaits. Remove only the entry that
      // was sent, and ignore a newer entry that replaced it.
      if (_entries.remove(entry)) sent++;
      await _save();
    }
    return sent;
  }

  /// Saves writes in order so an older snapshot cannot replace a newer one.
  Future<void> _save() {
    final snapshot =
        _entries.map((entry) => Map<String, dynamic>.from(entry)).toList();
    final write = _persistChain.then((_) => _persist(snapshot));
    _persistChain = write.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return write;
  }
}
