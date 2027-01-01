import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'os_key_store.dart';

/// Encrypts small secrets (such as server tokens) before they are saved.
///
/// It uses HMAC-SHA256 with a random device key: one HMAC stream hides the
/// bytes (encrypt), and a second HMAC checks that nobody changed them.
/// The key is kept in its own file, apart from the saved login.
class SecretBox {
  SecretBox(List<int> key, {bool persistent = true})
    : _key = List<int>.unmodifiable(key),
      _persistent = persistent {
    if (key.length < 32) {
      throw ArgumentError('The encryption key must be 32 bytes.');
    }
  }

  static const String versionPrefix = 'v1:';
  static const int _nonceLength = 16;
  static const int _macLength = 32;

  final List<int> _key;
  final bool _persistent;

  /// False when this box uses a temporary in-memory key that cannot be used
  /// after the app closes.
  bool get canPersist => _persistent;

  /// Makes a new SecretBox with a random key.
  factory SecretBox.generate({bool persistent = true}) {
    final random = Random.secure();
    return SecretBox(
      List<int>.generate(32, (_) => random.nextInt(256)),
      persistent: persistent,
    );
  }

  /// Loads the device key from the system keyring when possible, or from
  /// [file] with owner-only permissions. The default file is in the app
  /// support folder and is only used when no keyring is available.
  ///
  /// When [file] is given, that file is always used and the keyring is not
  /// touched. An old key file is moved into the keyring once it works.
  static Future<SecretBox> load({
    File? file,
    TokenKeyStore? keyStore,
    Directory? supportDirectory,
  }) async {
    if (file != null) return _loadFromFile(file);
    final dir = supportDirectory ?? await getApplicationSupportDirectory();
    final keyFile = File(p.join(dir.path, 'remote_key.bin'));
    final store = keyStore ?? SecretServiceKeyStore();
    final read = await store.readResult();
    if (read.status == TokenKeyStatus.found) {
      final stored = read.key;
      if (stored != null && stored.length >= 32) {
        return SecretBox(stored.sublist(0, 32));
      }
      // A short or broken value is treated like a missing key. The next
      // write replaces it.
    }
    if (read.status == TokenKeyStatus.unavailable) {
      // The keyring may hold a key that is temporarily unreadable. Do not
      // write or replace a key file, and do not treat its key as durable:
      // the keyring key wins when it unlocks. Callers must defer secret
      // migration and durable writes.
      if (await keyFile.exists()) {
        return _loadFromFile(keyFile, create: false, persistent: false);
      }
      return SecretBox.generate(persistent: false);
    }
    if (await keyFile.exists()) {
      final box = await _loadFromFile(keyFile);
      // Move the old key into the keyring, then remove the file.
      if (await store.write(box._key)) {
        try {
          await keyFile.delete();
        } catch (_) {
          // Best effort. A leftover file is not used while the keyring works.
        }
      }
      return box;
    }
    final box = SecretBox.generate();
    if (await store.write(box._key)) return box;
    await _writeKeyFile(keyFile, box._key);
    return box;
  }

  static Future<SecretBox> _loadFromFile(
    File keyFile, {
    bool create = true,
    bool persistent = true,
  }) async {
    if (await keyFile.exists()) {
      try {
        final bytes = await keyFile.readAsBytes();
        if (bytes.length >= 32) {
          return SecretBox(bytes.sublist(0, 32), persistent: persistent);
        }
      } catch (_) {
        // Treat an unreadable file like a missing key below.
      }
      if (!create) return SecretBox.generate(persistent: false);
    } else if (!create) {
      return SecretBox.generate(persistent: false);
    }
    final box = SecretBox.generate();
    await _writeKeyFile(keyFile, box._key);
    return box;
  }

  static Future<void> _writeKeyFile(File keyFile, List<int> key) async {
    await keyFile.parent.create(recursive: true);
    final temp = File(
      '${keyFile.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    try {
      if (Platform.isWindows) {
        await temp.writeAsBytes(key, flush: true);
        if (await keyFile.exists()) {
          await keyFile.delete();
        }
      } else {
        // Create the file, restrict its permissions, and only then write the
        // key bytes. Fail closed if owner-only permissions cannot be set.
        await temp.create(exclusive: true);
        final chmod = await Process.run('chmod', ['600', temp.path]);
        if (chmod.exitCode != 0) {
          throw FileSystemException(
            'Could not set owner-only permissions on the key file.',
            temp.path,
          );
        }
        await temp.writeAsBytes(key, flush: true);
      }
      await temp.rename(keyFile.path);
    } catch (_) {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {}
      rethrow;
    }
  }

  String encrypt(String plainText) {
    final random = Random.secure();
    final nonce = List<int>.generate(_nonceLength, (_) => random.nextInt(256));
    final data = utf8.encode(plainText);
    final stream = _keystream(nonce, data.length);
    final cipher = List<int>.generate(data.length, (i) => data[i] ^ stream[i]);
    final mac = _mac(nonce, cipher);
    return '$versionPrefix${base64Url.encode([...nonce, ...cipher, ...mac])}';
  }

  /// Returns the plain text, or null when the data is damaged or was made
  /// with another key.
  String? decrypt(String encoded) {
    if (!encoded.startsWith(versionPrefix)) return null;
    try {
      final raw = base64Url.decode(encoded.substring(versionPrefix.length));
      if (raw.length < _nonceLength + _macLength) return null;
      final nonce = raw.sublist(0, _nonceLength);
      final cipher = raw.sublist(_nonceLength, raw.length - _macLength);
      final mac = raw.sublist(raw.length - _macLength);
      if (!_constantTimeEquals(mac, _mac(nonce, cipher))) return null;
      final stream = _keystream(nonce, cipher.length);
      final data = List<int>.generate(
        cipher.length,
        (i) => cipher[i] ^ stream[i],
      );
      return utf8.decode(data);
    } catch (_) {
      return null;
    }
  }

  List<int> _subKey(String label) =>
      Hmac(sha256, _key).convert(utf8.encode(label)).bytes;

  List<int> _keystream(List<int> nonce, int length) {
    final encKey = _subKey('enc');
    final out = <int>[];
    var counter = 0;
    while (out.length < length) {
      final input = <int>[
        ...nonce,
        (counter >> 24) & 0xff,
        (counter >> 16) & 0xff,
        (counter >> 8) & 0xff,
        counter & 0xff,
      ];
      out.addAll(Hmac(sha256, encKey).convert(input).bytes);
      counter++;
    }
    return out.sublist(0, length);
  }

  List<int> _mac(List<int> nonce, List<int> cipher) {
    return Hmac(sha256, _subKey('mac')).convert([...nonce, ...cipher]).bytes;
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

/// Header names whose values must not appear in logs.
const String redactedHeaderKeys =
    'authorization|proxy-authorization|proxy_authorization|'
    'cookie|set-cookie|set_cookie';

/// Parameter and field names whose values must not appear in logs.
const String redactedSecretKeys =
    'api_key|apikey|api_sig|apisig|api_secret|apisecret|client_id|clientid|'
    'client_secret|clientsecret|access_token|accesstoken|refresh_token|'
    'refreshtoken|id_token|idtoken|session_key|sessionkey|token|password|'
    'passwd|secret|auth|key|$redactedHeaderKeys';

/// Query keys with short names that are not safe to match in free text.
const String _shortQueryKeys = 't|s|p';

/// Query parameter names that can carry a user name or email address.
const String privateQueryKeys =
    'u|user|username|email|login|visitordata|visitor_data';

final RegExp _secretQueryPattern = RegExp(
  '([?&](?:$redactedSecretKeys|$_shortQueryKeys)=)[^&\\s"\'<>]+',
  caseSensitive: false,
);

/// Replaces login values in URLs inside log text with `***`.
String redactSecrets(String text) {
  return text.replaceAllMapped(
    _secretQueryPattern,
    (match) => '${match[1]}***',
  );
}
