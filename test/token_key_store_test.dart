import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/os_key_store.dart';
import 'package:gyawun/services/secret_box.dart';

/// Keeps keys in memory, like a keyring would between app starts.
class MemoryKeyStore implements TokenKeyStore {
  List<int>? key;
  bool available;
  int writes = 0;
  int deletes = 0;

  MemoryKeyStore({this.key, this.available = true});

  @override
  Future<List<int>?> read() async => available ? key : null;

  @override
  Future<bool> write(List<int> value) async {
    if (!available) return false;
    key = List<int>.from(value);
    writes++;
    return true;
  }

  @override
  Future<void> delete() async {
    key = null;
    deletes++;
  }
}

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('mj-key-test');
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  File keyFile() => File('${dir.path}/remote_key.bin');

  test('stores a new key in the keyring and keeps it there', () async {
    final store = MemoryKeyStore();
    final first = await SecretBox.load(keyStore: store, supportDirectory: dir);
    expect(store.key, isNotNull);
    expect(store.key!.length, 32);
    expect(
      keyFile().existsSync(),
      false,
      reason: 'no key file when keyring works',
    );

    final encrypted = first.encrypt('token-1');
    final second = await SecretBox.load(keyStore: store, supportDirectory: dir);
    expect(second.decrypt(encrypted), 'token-1');
    expect(store.writes, 1);
  });

  test('falls back to a key file when the keyring is not available', () async {
    final store = MemoryKeyStore(available: false);
    final first = await SecretBox.load(keyStore: store, supportDirectory: dir);
    expect(keyFile().existsSync(), true);
    expect(keyFile().lengthSync(), 32);
    final mode = keyFile().statSync().mode & 0x1ff;
    if (!Platform.isWindows) {
      expect(mode, 0x180, reason: 'key file must be owner-only (600)');
    }

    final encrypted = first.encrypt('token-2');
    // A later start with a working keyring uses the saved file key once and
    // moves it into the keyring.
    final later = MemoryKeyStore();
    final second = await SecretBox.load(keyStore: later, supportDirectory: dir);
    expect(second.decrypt(encrypted), 'token-2');
    expect(later.key, isNotNull);
    expect(keyFile().existsSync(), false, reason: 'moved into the keyring');
  });

  test('uses the key file again while the keyring stays down', () async {
    final down = MemoryKeyStore(available: false);
    final first = await SecretBox.load(keyStore: down, supportDirectory: dir);
    final encrypted = first.encrypt('token-3');
    final second = await SecretBox.load(keyStore: down, supportDirectory: dir);
    expect(second.decrypt(encrypted), 'token-3');
  });

  test('ignores a short or broken keyring value', () async {
    final store = MemoryKeyStore(key: List<int>.filled(8, 7));
    final box = await SecretBox.load(keyStore: store, supportDirectory: dir);
    expect(store.key!.length, 32);
    expect(box.decrypt(box.encrypt('token-4')), 'token-4');
  });

  test('a different key from the keyring cannot decrypt old data', () async {
    final store = MemoryKeyStore();
    final first = await SecretBox.load(keyStore: store, supportDirectory: dir);
    final encrypted = first.encrypt('token-5');
    final other = SecretBox(List<int>.filled(32, 9));
    expect(other.decrypt(encrypted), isNull);
  });

  test('explicit key file never touches the keyring', () async {
    final store = MemoryKeyStore();
    final box = await SecretBox.load(file: keyFile(), keyStore: store);
    expect(store.writes, 0);
    expect(store.key, isNull);
    expect(keyFile().existsSync(), true);
    expect(box.decrypt(box.encrypt('token-6')), 'token-6');
  });
}
