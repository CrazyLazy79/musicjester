import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:flutter/foundation.dart';

/// Only a confirmed missing service or session bus counts as a missing key.
/// Auth, protocol, timeout and locked/keyring errors stay unavailable so
/// SecretBox does not create a new file key while the keyring may still hold
/// the real key.
@visibleForTesting
TokenKeyReadResult keyReadErrorResult(Object error) {
  if (error is DBusServiceUnknownException || error is SocketException) {
    return TokenKeyReadResult.missing;
  }
  return TokenKeyReadResult.unavailable;
}

/// Returns the first unlocked key item, or throws when a matching item is
/// only in the locked list. A locked item must not look like a missing key.
DBusObjectPath? unlockedKeyItem({
  required List<DBusObjectPath> unlocked,
  required List<DBusObjectPath> locked,
}) {
  if (unlocked.isNotEmpty) return unlocked.first;
  if (locked.isNotEmpty) {
    throw StateError('The keyring item is locked.');
  }
  return null;
}

/// The result of looking for the device key in a [TokenKeyStore].
enum TokenKeyStatus { found, missing, unavailable }

class TokenKeyReadResult {
  final TokenKeyStatus status;
  final List<int>? key;

  const TokenKeyReadResult._(this.status, this.key);

  static const TokenKeyReadResult missing = TokenKeyReadResult._(
    TokenKeyStatus.missing,
    null,
  );
  static const TokenKeyReadResult unavailable = TokenKeyReadResult._(
    TokenKeyStatus.unavailable,
    null,
  );

  factory TokenKeyReadResult.found(List<int> key) =>
      TokenKeyReadResult._(TokenKeyStatus.found, List<int>.unmodifiable(key));
}

/// Where the [SecretBox] device key is kept between app starts.
abstract class TokenKeyStore {
  /// Returns the saved key, or null when none is saved or it cannot be read.
  Future<List<int>?> read();

  /// Saves [key]. Returns true when the key was stored.
  Future<bool> write(List<int> key);

  /// Removes the saved key, when there is one.
  Future<void> delete();

  /// Tells a missing key apart from a keyring that cannot be read now.
  ///
  /// Stores that do not override this method keep the old behaviour: a null
  /// result from [read] means that no key is saved.
  Future<TokenKeyReadResult> readResult() async {
    final key = await read();
    return key == null
        ? TokenKeyReadResult.missing
        : TokenKeyReadResult.found(key);
  }
}

/// Keeps the device key in the freedesktop Secret Service (the system
/// keyring on Linux: GNOME Keyring, KWallet, ...).
///
/// The key is stored as one item with fixed attributes. The D-Bus calls use
/// a short timeout and never prompt the user. When there is no keyring,
/// or it is locked, the calls fail and the caller falls back to a key file.
class SecretServiceKeyStore implements TokenKeyStore {
  SecretServiceKeyStore({
    this.attributes = const {
      'service': 'app.musicjester',
      'username': 'remote_key',
    },
    this.label = 'Music Jester server key',
    this.timeout = const Duration(seconds: 5),
    DBusClient? client,
  }) : _client = client;

  static const String _busName = 'org.freedesktop.secrets';
  static const String _servicePath = '/org/freedesktop/secrets';
  static const String _serviceInterface = 'org.freedesktop.Secret.Service';
  static const String _collectionInterface =
      'org.freedesktop.Secret.Collection';
  static const String _itemInterface = 'org.freedesktop.Secret.Item';
  static const String _contentType = 'application/octet-stream';

  final Map<String, String> attributes;
  final String label;
  final Duration timeout;
  DBusClient? _client;

  @override
  Future<List<int>?> read() async => (await readResult()).key;

  @override
  Future<TokenKeyReadResult> readResult() {
    if (!Platform.isLinux) return Future.value(TokenKeyReadResult.missing);
    return _runRead(() async {
      final client = _connect();
      final session = await _openSession(client);
      final item = await _findItem(client);
      if (item == null) return TokenKeyReadResult.missing;
      final bytes = await _getSecret(client, item, session);
      if (bytes == null || bytes.length < 32) {
        return TokenKeyReadResult.missing;
      }
      return TokenKeyReadResult.found(bytes);
    });
  }

  @override
  Future<bool> write(List<int> key) {
    if (!Platform.isLinux) return Future.value(false);
    return _run(() async {
      final client = _connect();
      final session = await _openSession(client);
      final existing = await _findItem(client);
      final secret = DBusStruct([
        DBusObjectPath(session),
        DBusArray.byte(const []),
        DBusArray.byte(key),
        DBusString(_contentType),
      ]);
      if (existing != null) {
        await DBusRemoteObject(
          client,
          name: _busName,
          path: existing,
        ).callMethod(_itemInterface, 'SetSecret', [
          secret,
        ], replySignature: DBusSignature(''));
        return true;
      }
      final collection = await _findCollection(client);
      if (collection == null) return false;
      final properties = DBusDict.stringVariant({
        'org.freedesktop.Secret.Item.Label': DBusString(label),
        'org.freedesktop.Secret.Item.Attributes':
            DBusDict(DBusSignature('s'), DBusSignature('s'), {
              for (final entry in attributes.entries)
                DBusString(entry.key): DBusString(entry.value),
            }),
      });
      await DBusRemoteObject(
        client,
        name: _busName,
        path: collection,
      ).callMethod(_collectionInterface, 'CreateItem', [
        properties,
        secret,
        DBusBoolean(true),
      ], replySignature: DBusSignature('oo'));
      return true;
    }).then((value) => value ?? false);
  }

  @override
  Future<void> delete() {
    if (!Platform.isLinux) return Future.value();
    return _run(() async {
      final client = _connect();
      await _openSession(client);
      final search = await _searchItems(client);
      for (final item in [...search.unlocked, ...search.locked]) {
        try {
          await DBusRemoteObject(client, name: _busName, path: item).callMethod(
            _itemInterface,
            'Delete',
            const [],
            replySignature: DBusSignature('o'),
          );
        } catch (_) {
          // Keep going with the other matches.
        }
      }
      return true;
    }).then((_) {});
  }

  DBusClient _connect() => _client ??= DBusClient.session();

  /// Runs [action] with a timeout and closes the connection afterwards.
  /// Any failure (no bus, no keyring, locked keyring) returns null.
  Future<T?> _run<T>(Future<T?> Function() action) async {
    try {
      final result = await action().timeout(timeout);
      return result;
    } catch (_) {
      return null;
    } finally {
      await _closeClient();
    }
  }

  Future<TokenKeyReadResult> _runRead(
    Future<TokenKeyReadResult> Function() action,
  ) async {
    try {
      return await action().timeout(timeout);
    } catch (error) {
      return keyReadErrorResult(error);
    } finally {
      await _closeClient();
    }
  }

  Future<void> _closeClient() async {
    final client = _client;
    _client = null;
    if (client != null) {
      try {
        await client.close();
      } catch (_) {}
    }
  }

  Future<String> _openSession(DBusClient client) async {
    final result =
        await DBusRemoteObject(
          client,
          name: _busName,
          path: DBusObjectPath(_servicePath),
        ).callMethod(_serviceInterface, 'OpenSession', [
          DBusString('plain'),
          DBusVariant(DBusString('')),
        ], replySignature: DBusSignature('vo'));
    return result.returnValues[1].asObjectPath().value;
  }

  Future<({List<DBusObjectPath> unlocked, List<DBusObjectPath> locked})>
  _searchItems(DBusClient client) async {
    final result =
        await DBusRemoteObject(
          client,
          name: _busName,
          path: DBusObjectPath(_servicePath),
        ).callMethod(_serviceInterface, 'SearchItems', [
          DBusDict(DBusSignature('s'), DBusSignature('s'), {
            for (final entry in attributes.entries)
              DBusString(entry.key): DBusString(entry.value),
          }),
        ], replySignature: DBusSignature('aoao'));
    final unlocked = result.returnValues[0].asObjectPathArray().toList();
    final locked = result.returnValues[1].asObjectPathArray().toList();
    return (unlocked: unlocked, locked: locked);
  }

  Future<DBusObjectPath?> _findItem(DBusClient client) async {
    final search = await _searchItems(client);
    return unlockedKeyItem(unlocked: search.unlocked, locked: search.locked);
  }

  Future<List<int>?> _getSecret(
    DBusClient client,
    DBusObjectPath item,
    String session,
  ) async {
    final result = await DBusRemoteObject(client, name: _busName, path: item)
        .callMethod(_itemInterface, 'GetSecret', [
          DBusObjectPath(session),
        ], replySignature: DBusSignature('(oayays)'));
    final secret = result.returnValues[0].asStruct();
    return secret[2].asByteArray().toList();
  }

  /// Returns the path of an unlocked, persistent collection. Locked
  /// collections are skipped because opening them may ask for a password.
  Future<DBusObjectPath?> _findCollection(DBusClient client) async {
    final service = DBusRemoteObject(
      client,
      name: _busName,
      path: DBusObjectPath(_servicePath),
    );
    final collections = (await service.getProperty(
      _serviceInterface,
      'Collections',
    )).asObjectPathArray();
    DBusObjectPath? fallback;
    for (final path in collections) {
      final collection = DBusRemoteObject(client, name: _busName, path: path);
      final locked = (await collection.getProperty(
        _collectionInterface,
        'Locked',
      )).asBoolean();
      if (locked) continue;
      // The "session" collection is not kept across logins.
      if (path.value == '/org/freedesktop/secrets/collection/session') {
        continue;
      }
      final label = (await collection.getProperty(
        _collectionInterface,
        'Label',
      )).asString();
      if (label.toLowerCase() == 'login' ||
          path.value == '/org/freedesktop/secrets/collection/login') {
        return path;
      }
      fallback ??= path;
    }
    return fallback;
  }
}
