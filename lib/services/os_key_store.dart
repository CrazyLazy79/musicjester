import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';

/// Where the [SecretBox] device key is kept between app starts.
abstract class TokenKeyStore {
  /// Returns the saved key, or null when none is saved or it cannot be read.
  Future<List<int>?> read();

  /// Saves [key]. Returns true when the key was stored.
  Future<bool> write(List<int> key);

  /// Removes the saved key, when there is one.
  Future<void> delete();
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
  Future<List<int>?> read() {
    if (!Platform.isLinux) return Future.value(null);
    return _run(() async {
      final client = _connect();
      final session = await _openSession(client);
      final item = await _findItem(client);
      if (item == null) return null;
      final bytes = await _getSecret(client, item, session);
      if (bytes == null || bytes.length < 32) return null;
      return bytes;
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
      final items = await _searchItems(client);
      for (final item in items) {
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
      final client = _client;
      _client = null;
      if (client != null) {
        try {
          await client.close();
        } catch (_) {}
      }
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

  Future<List<DBusObjectPath>> _searchItems(DBusClient client) async {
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
    return unlocked;
  }

  Future<DBusObjectPath?> _findItem(DBusClient client) async {
    final items = await _searchItems(client);
    return items.isEmpty ? null : items.first;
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
