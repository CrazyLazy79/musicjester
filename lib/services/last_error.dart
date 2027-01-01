import 'dart:convert';
import 'dart:io';

import 'secret_box.dart';

/// Maximum length of the saved error text. Stack traces are already short.
const int maxLastErrorChars = 4000;

final RegExp _urlUserInfoPattern = RegExp(
  r'([a-zA-Z][a-zA-Z0-9+.-]*://)[^/\s@]+@',
);
final RegExp _quotedSecretPattern = RegExp(
  '(["\']?(?:$redactedSecretKeys)["\']?[ \\t]*[:=][ \\t]*)'
  '(["\'])([^"\'\\r\\n]*?)(\\2)',
  caseSensitive: false,
);
final RegExp _headerPattern = RegExp(
  '(["\']?(?:$redactedHeaderKeys)["\']?[ \\t]*[:=][ \\t]*)'
  '(?!["\'])[^|\\r\\n]+',
  caseSensitive: false,
);
final RegExp _bearerPattern = RegExp(
  r'\bBearer\s+[A-Za-z0-9._~+/=-]+',
  caseSensitive: false,
);
final RegExp _sensitivePairPattern = RegExp(
  '(["\']?(?:$redactedSecretKeys)["\']?[ \\t]*[:=][ \\t]*)'
  '(["\']?)([^"\'&\\s,;|}\\]]+)',
  caseSensitive: false,
);
final RegExp _privateQueryPattern = RegExp(
  '([?&](?:$privateQueryKeys)=)[^&\\s"\'<>]+',
  caseSensitive: false,
);
final RegExp _emailPattern = RegExp(
  r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
);
final RegExp _homePathPattern = RegExp(r'(/(?:home|Users)/)[^/\s]+');
final RegExp _windowsUserPathPattern = RegExp(
  r'([A-Za-z]:[\\/]+Users[\\/]+)[^\\/\s]+',
  caseSensitive: false,
);

String _cleanTag(String tag) {
  final clean = tag.replaceAll(RegExp(r'\s+'), ' ').trim();
  return clean.isEmpty ? 'app' : clean;
}

String _truncateErrorText(String text) {
  if (text.length <= maxLastErrorChars) return text;
  final chars = text.runes.take(maxLastErrorChars);
  return '${String.fromCharCodes(chars)}…';
}

/// Removes login values, tokens, email addresses and user folder names from
/// error text before it is saved or shared.
String sanitizeLastErrorText(String text) {
  var out = redactSecrets(text);
  out = out.replaceAllMapped(_urlUserInfoPattern, (match) => '${match[1]}***@');
  out = out.replaceAllMapped(
    _quotedSecretPattern,
    (match) => '${match[1]}${match[2]}***${match[4]}',
  );
  out = out.replaceAllMapped(_headerPattern, (match) => '${match[1]}***');
  out = out.replaceAllMapped(_bearerPattern, (_) => 'Bearer ***');
  out = out.replaceAllMapped(
    _sensitivePairPattern,
    (match) => '${match[1]}${match[2]}***',
  );
  out = out.replaceAllMapped(_privateQueryPattern, (match) => '${match[1]}***');
  out = out.replaceAll(_emailPattern, '<email>');
  out = out.replaceAllMapped(_homePathPattern, (match) => '${match[1]}<user>');
  out = out.replaceAllMapped(
    _windowsUserPathPattern,
    (match) => '${match[1]}<user>',
  );
  out = out.replaceAll('\u0000', '');
  return _truncateErrorText(out.trim());
}

/// The most recent app error, kept on the device.
class LastErrorRecord {
  LastErrorRecord({
    required this.time,
    required String tag,
    required String message,
  }) : tag = sanitizeLastErrorText(_cleanTag(tag)),
       message = sanitizeLastErrorText(message);

  final DateTime time;
  final String tag;
  final String message;

  Map<String, dynamic> toJson() => {
    'time': time.toUtc().toIso8601String(),
    'tag': tag,
    'message': message,
  };

  String encode() => jsonEncode(toJson());

  static LastErrorRecord? decode(String raw) {
    try {
      final data = jsonDecode(raw);
      if (data is! Map) return null;
      final timeValue = data['time'];
      final tagValue = data['tag'];
      final messageValue = data['message'];
      if (timeValue is! String ||
          tagValue is! String ||
          messageValue is! String ||
          messageValue.trim().isEmpty) {
        return null;
      }
      final time = DateTime.tryParse(timeValue);
      if (time == null) return null;
      return LastErrorRecord(
        time: time.toUtc(),
        tag: tagValue,
        message: messageValue,
      );
    } catch (_) {
      return null;
    }
  }

  String get formattedTime {
    final local = time.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  String get summary {
    final oneLine = message.replaceAll(RegExp(r'\s+'), ' ').trim();
    final value = oneLine.isEmpty ? 'No details' : oneLine;
    if (value.length <= 180) return value;
    return '${value.substring(0, 179)}…';
  }

  String get shareLine => '${time.toLocal().toIso8601String()} [$tag] $message';
}

/// Saves the last error in a small JSON file inside the app support folder.
class LastErrorStore {
  LastErrorStore(this.file);

  final File file;

  Future<LastErrorRecord?> read() async {
    try {
      if (!await file.exists()) return null;
      return LastErrorRecord.decode(await file.readAsString());
    } catch (_) {
      return null;
    }
  }

  void writeSync(LastErrorRecord record) {
    try {
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(record.encode(), flush: true);
    } catch (_) {
      // The last error record is best effort and must never cause an error.
    }
  }

  Future<void> clear() async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Ignore a file that cannot be removed.
    }
  }
}
