import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/playback_state.dart';
import 'package:gyawun/services/remote_music_service.dart';
import 'package:gyawun/services/secret_box.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/utils/url_policy.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late File keyFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mj-remote-test');
    Hive.init('${tempDir.path}/hive');
    keyFile = File('${tempDir.path}/remote_key.bin');
  });

  Future<RemoteMusicService> createService({http.Client? client}) {
    return RemoteMusicService.create(client: client, keyFile: keyFile);
  }

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  http.Response jsonResponse(Object body, {int status = 200}) {
    return http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  Map<String, dynamic> subsonicOk(Map<String, dynamic> body) {
    return {
      'subsonic-response': {'status': 'ok', 'version': '1.16.1', ...body},
    };
  }

  Map<String, dynamic> subsonicFailed(int code, String message) {
    return {
      'subsonic-response': {
        'status': 'failed',
        'version': '1.16.1',
        'error': {'code': code, 'message': message},
      },
    };
  }

  test('encrypts the saved token and keeps it across a restart', () async {
    final service = await createService(
      client: MockClient((request) async {
        if (request.url.path == '/rest/ping.view') {
          return http.Response('not found', 404);
        }
        return jsonResponse({
          'User': {'Id': 'user-1'},
          'AccessToken': 'tok-secret-123',
        });
      }),
    );
    await service.connect(
      serverUrl: 'https://jelly.test',
      username: 'lester',
      password: 'secret',
    );

    final saved = Hive.box(RemoteMusicService.boxName).get('TOKEN') as String;
    expect(saved, isNot(contains('tok-secret-123')));
    expect(saved.startsWith(SecretBox.versionPrefix), true);
    final rawBoxFile = File('${tempDir.path}/hive/remote_music.hive');
    if (await rawBoxFile.exists()) {
      final bytes = latin1.decode(await rawBoxFile.readAsBytes());
      expect(bytes.contains('tok-secret-123'), false);
    }
    expect(service.streamUrlForTrack('trk-1'), contains('tok-secret-123'));

    await Hive.close();
    Hive.init('${tempDir.path}/hive');
    final restored = await createService(
      client: MockClient((_) async => http.Response('', 404)),
    );
    expect(restored.isLoggedIn, true);
    expect(restored.streamUrlForTrack('trk-1'), contains('tok-secret-123'));
  });

  test('encrypts an old plain-text saved login on load', () async {
    final box = await Hive.openBox(RemoteMusicService.boxName);
    await box.putAll({
      'KIND': 'jellyfin',
      'URL': 'https://jelly.test',
      'USERNAME': 'lester',
      'TOKEN': 'old-plain-token',
      'USER_ID': 'user-1',
    });
    final service = await createService(
      client: MockClient((_) async => http.Response('', 404)),
    );
    expect(service.isLoggedIn, true);
    expect(service.streamUrlForTrack('t-1'), contains('old-plain-token'));

    // The migration save runs in the background.
    for (var i = 0; i < 20; i++) {
      final now = box.get('TOKEN') as String?;
      if (now != null && now.startsWith(SecretBox.versionPrefix)) break;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    final saved = box.get('TOKEN') as String;
    expect(saved.startsWith(SecretBox.versionPrefix), true);
    expect(saved.contains('old-plain-token'), false);
  });

  test('keeps an unreadable encrypted login during a keyring outage', () async {
    final key = SecretBox(List<int>.filled(32, 5));
    final service = await RemoteMusicService.create(
      client: MockClient((request) async {
        if (request.url.path == '/rest/ping.view') {
          return http.Response('', 404);
        }
        return jsonResponse({
          'User': {'Id': 'u1'},
          'AccessToken': 'tok-keep-1',
        });
      }),
      secretBox: key,
    );
    await service.connect(
      serverUrl: 'https://jelly.test',
      username: 'u',
      password: 'p',
    );
    final box = Hive.box(RemoteMusicService.boxName);
    final saved = box.get('TOKEN') as String;
    expect(saved.startsWith(SecretBox.versionPrefix), true);

    await Hive.close();
    Hive.init('${tempDir.path}/hive');
    final outage = await RemoteMusicService.create(
      client: MockClient((_) async => http.Response('', 404)),
      secretBox: SecretBox.generate(persistent: false),
    );
    expect(outage.isLoggedIn, false);
    expect(Hive.box(RemoteMusicService.boxName).get('TOKEN'), saved);

    await Hive.close();
    Hive.init('${tempDir.path}/hive');
    final restored = await RemoteMusicService.create(
      client: MockClient((_) async => http.Response('', 404)),
      secretBox: key,
    );
    expect(restored.isLoggedIn, true);
    expect(restored.streamUrlForTrack('t'), contains('tok-keep-1'));
  });

  test(
    'saves a new login token in readable form during a keyring outage',
    () async {
      final outage = await RemoteMusicService.create(
        client: MockClient((request) async {
          if (request.url.path == '/rest/ping.view') {
            return http.Response('', 404);
          }
          return jsonResponse({
            'User': {'Id': 'u1'},
            'AccessToken': 'tok-outage-2',
          });
        }),
        secretBox: SecretBox.generate(persistent: false),
      );
      await outage.connect(
        serverUrl: 'https://jelly.test',
        username: 'u',
        password: 'p',
      );
      final box = Hive.box(RemoteMusicService.boxName);
      final saved = box.get('TOKEN') as String;
      expect(saved, 'tok-outage-2');
      expect(saved.startsWith(SecretBox.versionPrefix), false);

      await Hive.close();
      Hive.init('${tempDir.path}/hive');
      final key = SecretBox(List<int>.filled(32, 8));
      final restored = await RemoteMusicService.create(
        client: MockClient((_) async => http.Response('', 404)),
        secretBox: key,
      );
      expect(restored.isLoggedIn, true);
      expect(restored.streamUrlForTrack('t'), contains('tok-outage-2'));
      final reopenedBox = Hive.box(RemoteMusicService.boxName);
      for (var i = 0; i < 20; i++) {
        final now = reopenedBox.get('TOKEN') as String?;
        if (now != null && now.startsWith(SecretBox.versionPrefix)) break;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      final migrated = reopenedBox.get('TOKEN') as String;
      expect(migrated.startsWith(SecretBox.versionPrefix), true);
      expect(key.decrypt(migrated), 'tok-outage-2');
    },
  );

  test('settings and remote music encrypt with the same secret box', () async {
    final key = SecretBox(List<int>.filled(32, 9));
    final settings = await SettingsManager.create(secretBox: key);
    final service = await RemoteMusicService.create(
      client: MockClient((request) async {
        if (request.url.path == '/rest/ping.view') {
          return http.Response('', 404);
        }
        return jsonResponse({
          'User': {'Id': 'u1'},
          'AccessToken': 'tok-shared',
        });
      }),
      secretBox: settings.secretBox,
    );
    await service.connect(
      serverUrl: 'https://jelly.test',
      username: 'u',
      password: 'p',
    );
    settings.setLastFmApiKeys(apiKey: 'api-key', apiSecret: 'lastfm-secret');

    final remoteSaved =
        Hive.box(RemoteMusicService.boxName).get('TOKEN') as String;
    final lastFmSaved =
        Hive.box('SETTINGS').get('LASTFM_API_SECRET_ENC') as String;

    expect(key.decrypt(remoteSaved), 'tok-shared');
    expect(key.decrypt(lastFmSaved), 'lastfm-secret');
  });

  test('drops a saved login that cannot be decrypted', () async {
    await Hive.close();
    Hive.init('${tempDir.path}/hive');
    final box = await Hive.openBox(RemoteMusicService.boxName);
    await box.putAll({
      'KIND': 'jellyfin',
      'URL': 'https://jelly.test',
      'USERNAME': 'lester',
      'TOKEN': SecretBox(List<int>.filled(32, 1)).encrypt('token-a'),
    });
    final service = await RemoteMusicService.create(
      client: MockClient((_) async => http.Response('', 404)),
      secretBox: SecretBox(List<int>.filled(32, 2)),
    );
    expect(service.isLoggedIn, false);
  });

  test(
    'ignores a saved login that uses plain http for a public host',
    () async {
      final box = await Hive.openBox(RemoteMusicService.boxName);
      await box.putAll({
        'KIND': 'jellyfin',
        'URL': 'http://jelly.test',
        'USERNAME': 'lester',
        'TOKEN': 'token-public-http',
      });
      final service = await createService(
        client: MockClient((_) async => http.Response('', 404)),
      );
      expect(service.isLoggedIn, false);
      expect(service.serverUrl, isNull);
    },
  );

  test('loads a saved login on a local plain http server', () async {
    final key = SecretBox(List<int>.filled(32, 3));
    final box = await Hive.openBox(RemoteMusicService.boxName);
    await box.putAll({
      'KIND': 'jellyfin',
      'URL': 'http://192.168.1.5:8096',
      'USERNAME': 'lester',
      'TOKEN': key.encrypt('token-local-http'),
    });
    final service = await RemoteMusicService.create(
      client: MockClient((_) async => http.Response('', 404)),
      secretBox: key,
    );
    expect(service.isLoggedIn, true);
    expect(service.serverUrl, 'http://192.168.1.5:8096');
    expect(service.streamUrlForTrack('t1'), contains('192.168.1.5:8096'));
  });

  test('redacts tokens in URLs inside log text', () {
    const subsonic =
        'GET https://music.test/rest/stream.view?u=lester&t=abc123&s=salty&id=s1';
    expect(
      redactSecrets(subsonic),
      'GET https://music.test/rest/stream.view?u=lester&t=***&s=***&id=s1',
    );
    const jellyfin =
        'Failed https://jelly.test/Audio/trk-1/stream?static=true&api_key=tok-abc 500';
    expect(
      redactSecrets(jellyfin),
      'Failed https://jelly.test/Audio/trk-1/stream?static=true&api_key=*** 500',
    );
    expect(redactSecrets('plain error'), 'plain error');
  });

  test('normalizes the server URL', () {
    expect(
      RemoteMusicService.normalizeServerUrl(' music.test/ '),
      'https://music.test',
    );
    expect(
      RemoteMusicService.normalizeServerUrl('http://192.168.1.5:4533///'),
      'http://192.168.1.5:4533',
    );
    expect(
      RemoteMusicService.normalizeServerUrl('https://host.test/jellyfin/'),
      'https://host.test/jellyfin',
    );
    expect(
      () => RemoteMusicService.normalizeServerUrl('   '),
      throwsA(isA<RemoteMusicException>()),
    );
    expect(
      () => RemoteMusicService.normalizeServerUrl('ftp://music.test'),
      throwsA(isA<RemoteMusicException>()),
    );
  });

  test('strips pasted web UI paths from the server URL', () {
    expect(
      RemoteMusicService.normalizeServerUrl(
        'http://192.168.1.10:8096/web/index.html',
      ),
      'http://192.168.1.10:8096',
    );
    expect(
      RemoteMusicService.normalizeServerUrl(
        'http://192.168.1.10:8096/web/index.html#!/home.html',
      ),
      'http://192.168.1.10:8096',
    );
    expect(
      RemoteMusicService.normalizeServerUrl('http://192.168.1.10:8096/web/'),
      'http://192.168.1.10:8096',
    );
    expect(
      RemoteMusicService.normalizeServerUrl(
        'http://192.168.1.10:8096/web/home.html',
      ),
      'http://192.168.1.10:8096',
    );
    expect(
      RemoteMusicService.normalizeServerUrl('jelly.test:8096/web'),
      'https://jelly.test:8096',
    );
    expect(
      RemoteMusicService.normalizeServerUrl(
        'https://host.test/jellyfin/web/index.html?foo=bar',
      ),
      'https://host.test/jellyfin',
    );
    expect(
      RemoteMusicService.normalizeServerUrl('https://music.test/app/'),
      'https://music.test',
    );
    expect(
      RemoteMusicService.normalizeServerUrl(
        'http://192.168.1.20:4533/app/#/album/123',
      ),
      'http://192.168.1.20:4533',
    );
    expect(
      RemoteMusicService.normalizeServerUrl('https://host.test/index.html'),
      'https://host.test',
    );
    expect(
      RemoteMusicService.normalizeServerUrl('https://host.test/webinar'),
      'https://host.test/webinar',
    );
    expect(
      () => RemoteMusicService.normalizeServerUrl('#/home.html'),
      throwsA(isA<RemoteMusicException>()),
    );
  });

  test('allows cleartext HTTP only for local addresses', () {
    for (final url in [
      'http://localhost:4533',
      'http://127.0.0.1:4533',
      'http://10.0.0.5:8096',
      'http://172.20.1.2:8096',
      'http://192.168.1.5:4533',
      'http://navidrome:4533',
      'http://box.local:8096',
    ]) {
      expect(RemoteMusicService.normalizeServerUrl(url), url);
    }
    for (final url in [
      'http://music.example.com',
      'http://jelly.test:8096',
      'http://8.8.8.8:4533',
      'http://172.32.0.1:4533',
    ]) {
      expect(
        () => RemoteMusicService.normalizeServerUrl(url),
        throwsA(
          predicate(
            (error) =>
                error is RemoteMusicException &&
                error.message.contains('https://'),
            'cleartext HTTP error',
          ),
        ),
      );
    }
    expect(
      RemoteMusicService.normalizeServerUrl('https://music.example.com'),
      'https://music.example.com',
    );
  });

  test('accepts https anywhere and plain http only for local hosts', () {
    expect(isSecureOrLocalUrl('https://music.example.com/a'), true);
    expect(isSecureOrLocalUrl('http://192.168.1.5:4533'), true);
    expect(isSecureOrLocalUrl('http://localhost:8096'), true);
    expect(isSecureOrLocalUrl('http://music.example.com'), false);
    expect(isSecureOrLocalUrl('http://8.8.8.8'), false);
    expect(isSecureOrLocalUrl('file:///tmp/song.mp3'), false);
    expect(isSecureOrLocalUrl('not a url'), false);
    expect(
      allowedNetworkUrl(' https://img.test/a.jpg '),
      'https://img.test/a.jpg',
    );
    expect(
      allowedNetworkUrl('http://192.168.1.5/a.jpg'),
      'http://192.168.1.5/a.jpg',
    );
    expect(allowedNetworkUrl('http://img.test/a.jpg'), '');
    expect(allowedNetworkUrl(null), '');
    expect(
      allowedNetworkUri('https://img.test/a.jpg'),
      Uri.parse('https://img.test/a.jpg'),
    );
    expect(
      allowedNetworkUri('http://192.168.1.5/a.jpg'),
      Uri.parse('http://192.168.1.5/a.jpg'),
    );
    expect(allowedNetworkUri('http://img.test/a.jpg'), isNull);
  });

  test(
    'accepts only local IPv6 ranges, not names that start with fc or fd',
    () {
      expect(isLocalServerHost('fcbank.com'), false);
      expect(isLocalServerHost('fd.example.com'), false);
      expect(isLocalServerHost('fc00::1'), true);
      expect(isLocalServerHost('fd12:3456:789a::1'), true);
      expect(isLocalServerHost('fe80::1'), true);
      expect(isLocalServerHost('::1'), true);
      expect(isLocalServerHost('2001:db8::1'), false);
    },
  );

  test(
    'Android network config keeps the required base cleartext allowance',
    () {
      final config = File(
        'android/app/src/main/res/xml/network_security_config.xml',
      ).readAsStringSync();
      // Android cannot limit cleartext to LAN IP ranges, and ExoPlayer needs
      // cleartext for LAN and loopback streams. Dart code limits public http.
      expect(
        RegExp(
          r'<base-config[^>]*cleartextTrafficPermitted="true"',
        ).hasMatch(config),
        true,
      );
      expect(config.contains('cleartextTrafficPermitted="false"'), false);
      expect(config.contains('lib/utils/url_policy.dart'), true);
    },
  );

  group('Subsonic login', () {
    test('logs in with a salted token and saves the login', () async {
      late Uri pingUri;
      final client = MockClient((request) async {
        pingUri = request.url;
        return jsonResponse(subsonicOk({}));
      });
      final service = await createService(client: client);
      await service.connect(
        serverUrl: 'music.test/',
        username: ' lester ',
        password: 'secret',
      );

      expect(pingUri.path, '/rest/ping.view');
      final params = pingUri.queryParameters;
      expect(params['u'], 'lester');
      expect(params['v'], '1.16.1');
      expect(params['c'], 'MusicJester');
      expect(params['f'], 'json');
      final salt = params['s']!;
      expect(salt, isNotEmpty);
      expect(params['t'], md5.convert(utf8.encode('secret$salt')).toString());
      expect(params.containsKey('p'), false);

      expect(service.isLoggedIn, true);
      expect(service.kind, RemoteServerKind.subsonic);
      expect(service.serverUrl, 'https://music.test');
      expect(service.username, 'lester');
      expect(service.serverHost, 'music.test');
      expect(service.serverName, 'Subsonic');
      final stored =
          Hive.box(RemoteMusicService.boxName).get('TOKEN') as String;
      expect(stored.startsWith(SecretBox.versionPrefix), true);
      expect(stored.contains(pingUri.queryParameters['t']!), false);

      await Hive.close();
      Hive.init('${tempDir.path}/hive');
      final restored = await createService(
        client: MockClient((_) async => http.Response('', 404)),
      );
      expect(restored.isLoggedIn, true);
      expect(restored.kind, RemoteServerKind.subsonic);
      expect(restored.serverUrl, 'https://music.test');
      expect(restored.username, 'lester');

      await restored.logout();
      expect(restored.isLoggedIn, false);
      await Hive.close();
      Hive.init('${tempDir.path}/hive');
      final afterLogout = await createService(
        client: MockClient((_) async => http.Response('', 404)),
      );
      expect(afterLogout.isLoggedIn, false);
    });

    test('reports a wrong password from a Subsonic server', () async {
      final paths = <String>[];
      final service = await createService(
        client: MockClient((request) async {
          paths.add(request.url.path);
          return jsonResponse(subsonicFailed(40, 'Wrong username or password'));
        }),
      );

      await expectLater(
        service.connect(
          serverUrl: 'https://music.test',
          username: 'lester',
          password: 'bad',
        ),
        throwsA(
          predicate(
            (error) =>
                error is RemoteMusicException &&
                error.message == 'Wrong username or password.',
            'wrong password error',
          ),
        ),
      );
      expect(service.isLoggedIn, false);
      expect(paths, ['/rest/ping.view']);
    });
  });

  group('Jellyfin login', () {
    test('falls back to the Jellyfin API when the ping is missing', () async {
      late http.Request authRequest;
      final service = await createService(
        client: MockClient((request) async {
          if (request.url.path == '/rest/ping.view') {
            return http.Response('<html>not found</html>', 404);
          }
          authRequest = request;
          return jsonResponse({
            'User': {'Id': 'user-1', 'Name': 'lester'},
            'AccessToken': 'tok-123',
          });
        }),
      );

      await service.connect(
        serverUrl: 'http://192.168.1.10:8096/',
        username: 'lester',
        password: 'secret',
      );

      expect(authRequest.method, 'POST');
      expect(authRequest.url.path, '/Users/AuthenticateByName');
      expect(authRequest.headers['Authorization'], contains('MediaBrowser'));
      expect(
        authRequest.headers['Authorization'],
        contains('Client="Music Jester"'),
      );
      final body = jsonDecode(authRequest.body) as Map<String, dynamic>;
      expect(body['Username'], 'lester');
      expect(body['Pw'], 'secret');

      expect(service.isLoggedIn, true);
      expect(service.kind, RemoteServerKind.jellyfin);
      expect(service.serverName, 'Jellyfin');
      expect(service.serverUrl, 'http://192.168.1.10:8096');
      expect(service.serverHost, '192.168.1.10:8096');
    });

    test('connects with a pasted Jellyfin web URL', () async {
      late Uri authUri;
      final service = await createService(
        client: MockClient((request) async {
          if (request.url.path == '/rest/ping.view') {
            return http.Response('not found', 404);
          }
          authUri = request.url;
          return jsonResponse({
            'User': {'Id': 'user-1'},
            'AccessToken': 'tok-123',
          });
        }),
      );

      await service.connect(
        serverUrl: 'http://192.168.1.10:8096/web/index.html#!/home.html',
        username: 'lester',
        password: 'secret',
      );

      expect(
        authUri.toString(),
        'http://192.168.1.10:8096/Users/AuthenticateByName',
      );
      expect(service.serverUrl, 'http://192.168.1.10:8096');
      expect(service.kind, RemoteServerKind.jellyfin);
    });

    test('reports a wrong password from a Jellyfin server', () async {
      final service = await createService(
        client: MockClient((request) async {
          if (request.url.path == '/rest/ping.view') {
            return http.Response('not found', 404);
          }
          return http.Response('Unauthorized', 401);
        }),
      );

      await expectLater(
        service.connect(
          serverUrl: 'https://jelly.test',
          username: 'lester',
          password: 'bad',
        ),
        throwsA(
          predicate(
            (error) =>
                error is RemoteMusicException &&
                error.message == 'Wrong username or password.',
            'wrong password error',
          ),
        ),
      );
      expect(service.isLoggedIn, false);
    });

    test('reports an unreachable server', () async {
      final service = await createService(
        client: MockClient((request) async {
          throw const SocketException('no route');
        }),
      );
      await expectLater(
        service.connect(
          serverUrl: 'https://music.test',
          username: 'lester',
          password: 'secret',
        ),
        throwsA(
          predicate(
            (error) =>
                error is RemoteMusicException &&
                error.message.contains('Could not reach the server'),
            'unreachable error',
          ),
        ),
      );
      expect(service.isLoggedIn, false);
    });
  });

  group('Subsonic library', () {
    Future<RemoteMusicService> loggedInSubsonic(
      Future<http.Response> Function(http.Request request) handler,
    ) async {
      final service = await createService(
        client: MockClient((request) async {
          if (request.url.path == '/rest/ping.view') {
            return jsonResponse(subsonicOk({}));
          }
          return handler(request);
        }),
      );
      await service.connect(
        serverUrl: 'https://music.test',
        username: 'lester',
        password: 'secret',
      );
      return service;
    }

    test('reads albums, tracks and builds a streamable song', () async {
      final service = await loggedInSubsonic((request) async {
        switch (request.url.path) {
          case '/rest/getAlbumList2.view':
            expect(request.url.queryParameters['type'], 'alphabeticalByName');
            expect(request.url.queryParameters['size'], '500');
            expect(request.url.queryParameters['offset'], '0');
            expect(request.url.queryParameters['u'], 'lester');
            return jsonResponse(
              subsonicOk({
                'albumList2': {
                  'album': [
                    {
                      'id': 'al-1',
                      'name': 'Blue Album',
                      'artist': 'The Tests',
                      'songCount': 2,
                      'year': 2020,
                      'coverArt': 'cov-1',
                    },
                    {'id': '', 'name': 'No id'},
                    {'id': 'al-bad', 'name': '  '},
                    'junk',
                  ],
                },
              }),
            );
          case '/rest/getAlbum.view':
            expect(request.url.queryParameters['id'], 'al-1');
            return jsonResponse(
              subsonicOk({
                'album': {
                  'id': 'al-1',
                  'name': 'Blue Album',
                  'coverArt': 'cov-1',
                  'song': [
                    {
                      'id': 's-1',
                      'title': 'First Song',
                      'artist': 'The Tests',
                      'album': 'Blue Album',
                      'duration': 185,
                      'coverArt': 'cov-1',
                    },
                    {
                      'id': 's-2',
                      'title': 'Second Song',
                      'album': 'Blue Album',
                      'duration': 0,
                    },
                  ],
                },
              }),
            );
        }
        return http.Response('not found', 404);
      });

      final albums = await service.fetchAlbums();
      expect(albums.length, 1);
      final album = albums.single;
      expect(album.id, 'al-1');
      expect(album.name, 'Blue Album');
      expect(album.artist, 'The Tests');
      expect(album.songCount, 2);
      expect(album.year, 2020);
      final coverUri = Uri.parse(album.coverUrl!);
      expect(coverUri.scheme, 'https');
      expect(coverUri.host, 'music.test');
      expect(coverUri.path, '/rest/getCoverArt.view');
      expect(coverUri.queryParameters['id'], 'cov-1');
      expect(coverUri.queryParameters['u'], 'lester');
      expect(coverUri.queryParameters['t'], isNotEmpty);

      final tracks = await service.fetchAlbumTracks('al-1');
      expect(tracks.length, 2);
      expect(tracks.first.id, 's-1');
      expect(tracks.first.title, 'First Song');
      expect(tracks.first.artist, 'The Tests');
      expect(tracks.first.albumName, 'Blue Album');
      expect(tracks.first.duration, const Duration(seconds: 185));
      expect(tracks.first.coverUrl, album.coverUrl);
      expect(tracks[1].artist, '');
      expect(tracks[1].duration, isNull);
      expect(tracks[1].coverUrl, album.coverUrl);

      final song = service.trackToSong(tracks.first);
      expect(song['videoId'], 'remote:subsonic:s-1');
      expect(song['remote'], true);
      expect(song['remoteId'], 's-1');
      expect(song['title'], 'First Song');
      expect(song['artist'], 'The Tests');
      expect(song['albumName'], 'Blue Album');
      expect(song['subtitle'], 'The Tests • Blue Album');
      expect(song['duration_seconds'], 185);
      expect(song['thumbnails'], [
        {'url': album.coverUrl},
      ]);
      expect(song.containsKey('streamUrl'), false);
      final streamUri = Uri.parse(service.streamUrlForTrack('s-1'));
      expect(streamUri.path, '/rest/stream.view');
      expect(streamUri.queryParameters['id'], 's-1');
      expect(streamUri.queryParameters['u'], 'lester');
      expect(streamUri.queryParameters['t'], isNotEmpty);
      expect(streamUri.queryParameters.containsKey('f'), false);

      final stored = songForStorage(song);
      final storedCover = Uri.parse(
        ((stored['thumbnails'] as List).first as Map)['url'] as String,
      );
      expect(storedCover.queryParameters.containsKey('u'), false);
      expect(storedCover.queryParameters.containsKey('t'), false);
      expect(storedCover.queryParameters.containsKey('s'), false);
      final hydrated = service.hydrateRemoteSong(stored);
      final hydratedCover = Uri.parse(
        ((hydrated['thumbnails'] as List).first as Map)['url'] as String,
      );
      expect(hydratedCover.queryParameters['u'], 'lester');
      expect(hydratedCover.queryParameters['t'], isNotEmpty);
      expect(hydrated.containsKey('streamUrl'), false);
    });

    test('omits cover and subtitle parts it does not have', () async {
      final service = await loggedInSubsonic(
        (request) async => jsonResponse(subsonicOk({'albumList2': {}})),
      );
      final song = service.trackToSong(
        const RemoteTrack(id: 's-9', title: 'Lonely Track'),
      );
      expect(song['subtitle'], 'Server music');
      expect(song.containsKey('duration_seconds'), false);
      expect(song.containsKey('thumbnails'), false);
      expect(song.containsKey('artist'), false);
    });

    test('searches albums on a Subsonic server', () async {
      final requests = <Uri>[];
      final service = await loggedInSubsonic((request) async {
        requests.add(request.url);
        expect(request.url.path, '/rest/search3.view');
        return jsonResponse(
          subsonicOk({
            'searchResult3': {
              'album': [
                {
                  'id': 'al-9',
                  'name': 'Blue Album',
                  'artist': 'The Tests',
                  'songCount': 4,
                  'coverArt': 'cov-9',
                },
                {'id': '', 'name': 'Broken'},
              ],
            },
          }),
        );
      });

      final albums = await service.searchAlbums('  blue  ');
      expect(albums.length, 1);
      expect(albums.single.id, 'al-9');
      expect(albums.single.name, 'Blue Album');
      expect(albums.single.songCount, 4);
      expect(Uri.parse(albums.single.coverUrl!).queryParameters['id'], 'cov-9');

      final params = requests.single.queryParameters;
      expect(params['query'], 'blue');
      expect(params['albumCount'], '100');
      expect(params['artistCount'], '0');
      expect(params['songCount'], '0');
      expect(params['u'], 'lester');

      expect(await service.searchAlbums('   '), isEmpty);
      expect(
        requests.length,
        1,
        reason: 'a blank query must not hit the server',
      );
    });

    test('searches tracks on a Subsonic server', () async {
      final requests = <Uri>[];
      final service = await loggedInSubsonic((request) async {
        requests.add(request.url);
        expect(request.url.path, '/rest/search3.view');
        return jsonResponse(
          subsonicOk({
            'searchResult3': {
              'song': [
                {
                  'id': 's-9',
                  'title': 'Blue Song',
                  'album': 'Blue Album',
                  'artist': 'The Tests',
                  'duration': 120,
                  'coverArt': 'cov-9',
                },
                {'id': '', 'title': 'Broken'},
              ],
            },
          }),
        );
      });

      final tracks = await service.searchTracks('  blue  ');
      expect(tracks.length, 1);
      expect(tracks.single.id, 's-9');
      expect(tracks.single.title, 'Blue Song');
      expect(tracks.single.artist, 'The Tests');

      final params = requests.single.queryParameters;
      expect(params['query'], 'blue');
      expect(params['songCount'], '50');
      expect(params['artistCount'], '0');
      expect(params['albumCount'], '0');

      expect(await service.searchTracks('   '), isEmpty);
      expect(requests.length, 1);
    });

    test('reports when the saved login is no longer valid', () async {
      final service = await loggedInSubsonic(
        (request) async =>
            jsonResponse(subsonicFailed(40, 'Wrong username or password')),
      );
      await expectLater(
        service.fetchAlbums(),
        throwsA(
          predicate(
            (error) =>
                error is RemoteMusicException &&
                error.message.contains('no longer valid'),
            'expired login error',
          ),
        ),
      );
    });

    test('reports a server error status', () async {
      final service = await loggedInSubsonic(
        (request) async => http.Response('oops', 503),
      );
      await expectLater(
        service.fetchAlbums(),
        throwsA(
          predicate(
            (error) =>
                error is RemoteMusicException && error.message.contains('503'),
            'server error with status code',
          ),
        ),
      );
    });
  });

  group('Jellyfin library', () {
    Future<RemoteMusicService> loggedInJellyfin(
      Future<http.Response> Function(http.Request request) handler,
    ) async {
      final service = await createService(
        client: MockClient((request) async {
          if (request.url.path == '/rest/ping.view') {
            return http.Response('not found', 404);
          }
          if (request.url.path == '/Users/AuthenticateByName') {
            return jsonResponse({
              'User': {'Id': 'user-1'},
              'AccessToken': 'tok-abc',
            });
          }
          expect(request.headers['X-Emby-Token'], 'tok-abc');
          expect(request.url.queryParameters['userId'], 'user-1');
          return handler(request);
        }),
      );
      await service.connect(
        serverUrl: 'https://jelly.test',
        username: 'lester',
        password: 'secret',
      );
      return service;
    }

    test('reads albums, tracks and builds a streamable song', () async {
      final service = await loggedInJellyfin((request) async {
        expect(request.url.path, '/Items');
        final params = request.url.queryParameters;
        if (params['IncludeItemTypes'] == 'MusicAlbum') {
          expect(params['Recursive'], 'true');
          expect(params['SortBy'], 'SortName');
          return jsonResponse({
            'Items': [
              {
                'Id': 'alb-1',
                'Name': 'Blue Album',
                'AlbumArtist': 'The Tests',
                'ChildCount': 2,
                'ProductionYear': 2020,
                'ImageTags': {'Primary': 'tag'},
              },
              {
                'Id': 'alb-2',
                'Name': 'No Art',
                'Artists': ['Artist A', 'Artist B'],
              },
              {'Id': '', 'Name': 'Bad'},
            ],
          });
        }
        if (params['IncludeItemTypes'] == 'Audio') {
          expect(params['ParentId'], 'alb-1');
          expect(params['Recursive'], 'true');
          expect(params['SortBy'], 'ParentIndexNumber,IndexNumber');
          return jsonResponse({
            'Items': [
              {
                'Id': 'trk-1',
                'Name': 'First Song',
                'Artists': ['The Tests'],
                'Album': 'Blue Album',
                'AlbumId': 'alb-1',
                'RunTimeTicks': 1850000000,
                'ImageTags': {'Primary': 'x'},
              },
              {
                'Id': 'trk-2',
                'Name': 'Second Song',
                'AlbumArtist': 'The Tests',
                'Album': 'Blue Album',
                'AlbumId': 'alb-1',
                'AlbumPrimaryImageTag': 'y',
              },
            ],
          });
        }
        return jsonResponse({'Items': []});
      });

      final albums = await service.fetchAlbums();
      expect(albums.length, 2);
      expect(albums.first.id, 'alb-1');
      expect(albums.first.name, 'Blue Album');
      expect(albums.first.artist, 'The Tests');
      expect(albums.first.songCount, 2);
      expect(albums.first.year, 2020);
      final coverUri = Uri.parse(albums.first.coverUrl!);
      expect(coverUri.path, '/Items/alb-1/Images/Primary');
      expect(coverUri.queryParameters['api_key'], 'tok-abc');
      expect(albums[1].artist, 'Artist A, Artist B');
      expect(albums[1].coverUrl, isNull);

      final tracks = await service.fetchAlbumTracks('alb-1');
      expect(tracks.length, 2);
      expect(tracks.first.id, 'trk-1');
      expect(tracks.first.title, 'First Song');
      expect(tracks.first.artist, 'The Tests');
      expect(tracks.first.albumName, 'Blue Album');
      expect(tracks.first.duration, const Duration(seconds: 185));
      expect(
        Uri.parse(tracks.first.coverUrl!).path,
        '/Items/trk-1/Images/Primary',
      );
      expect(tracks[1].artist, 'The Tests');
      expect(tracks[1].duration, isNull);
      expect(
        Uri.parse(tracks[1].coverUrl!).path,
        '/Items/alb-1/Images/Primary',
      );

      final song = service.trackToSong(tracks.first);
      expect(song['videoId'], 'remote:jellyfin:trk-1');
      expect(song['remote'], true);
      expect(song['subtitle'], 'The Tests • Blue Album');
      expect(song.containsKey('streamUrl'), false);
      final streamUri = Uri.parse(service.streamUrlForTrack('trk-1'));
      expect(streamUri.path, '/Audio/trk-1/stream');
      expect(streamUri.queryParameters['static'], 'true');
      expect(streamUri.queryParameters['api_key'], 'tok-abc');

      final stored = songForStorage(song);
      final storedCover = Uri.parse(
        ((stored['thumbnails'] as List).first as Map)['url'] as String,
      );
      expect(storedCover.queryParameters.containsKey('api_key'), false);
      final hydrated = service.hydrateRemoteSong(stored);
      final hydratedCover = Uri.parse(
        ((hydrated['thumbnails'] as List).first as Map)['url'] as String,
      );
      expect(hydratedCover.queryParameters['api_key'], 'tok-abc');
    });

    test('searches albums on a Jellyfin server', () async {
      late Uri requestedUri;
      final service = await loggedInJellyfin((request) async {
        requestedUri = request.url;
        expect(request.url.path, '/Items');
        return jsonResponse({
          'Items': [
            {
              'Id': 'alb-9',
              'Name': 'Blue Album',
              'AlbumArtist': 'The Tests',
              'ChildCount': 4,
              'ImageTags': {'Primary': 'tag'},
            },
          ],
        });
      });

      final albums = await service.searchAlbums('blue');
      expect(albums.length, 1);
      expect(albums.single.id, 'alb-9');
      expect(albums.single.name, 'Blue Album');
      expect(albums.single.songCount, 4);
      expect(
        Uri.parse(albums.single.coverUrl!).path,
        '/Items/alb-9/Images/Primary',
      );
      final params = requestedUri.queryParameters;
      expect(params['IncludeItemTypes'], 'MusicAlbum');
      expect(params['Recursive'], 'true');
      expect(params['SearchTerm'], 'blue');
      expect(params['Limit'], '100');
      expect(params['userId'], 'user-1');

      expect(await service.searchAlbums(''), isEmpty);
    });

    test('searches tracks on a Jellyfin server', () async {
      late Uri requestedUri;
      final service = await loggedInJellyfin((request) async {
        requestedUri = request.url;
        expect(request.url.path, '/Items');
        return jsonResponse({
          'Items': [
            {
              'Id': 'trk-9',
              'Name': 'Blue Song',
              'Artists': ['The Tests'],
              'Album': 'Blue Album',
              'AlbumId': 'alb-9',
              'RunTimeTicks': 1200000000,
            },
            {'Id': '', 'Name': 'Broken'},
          ],
        });
      });

      final tracks = await service.searchTracks('blue');
      expect(tracks.length, 1);
      expect(tracks.single.id, 'trk-9');
      expect(tracks.single.title, 'Blue Song');
      expect(tracks.single.artist, 'The Tests');
      final params = requestedUri.queryParameters;
      expect(params['IncludeItemTypes'], 'Audio');
      expect(params['Recursive'], 'true');
      expect(params['SearchTerm'], 'blue');
      expect(params['Limit'], '50');

      expect(await service.searchTracks(''), isEmpty);
    });

    test('reports an expired token', () async {
      final service = await loggedInJellyfin(
        (request) async => http.Response('Unauthorized', 401),
      );
      await expectLater(
        service.fetchAlbums(),
        throwsA(
          predicate(
            (error) =>
                error is RemoteMusicException &&
                error.message.contains('no longer valid'),
            'expired login error',
          ),
        ),
      );
    });

    test('pages albums with offset and limit', () async {
      final requests = <Uri>[];
      final service = await loggedInJellyfin((request) async {
        requests.add(request.url);
        final start = int.parse(request.url.queryParameters['StartIndex']!);
        if (start == 0) {
          return jsonResponse({
            'TotalRecordCount': 3,
            'Items': [
              {'Id': 'a1', 'Name': 'Album 1'},
              {'Id': 'a2', 'Name': 'Album 2'},
            ],
          });
        }
        return jsonResponse({
          'TotalRecordCount': 3,
          'Items': [
            {'Id': 'a3', 'Name': 'Album 3'},
          ],
        });
      });

      final first = await service.fetchAlbumsPage(offset: 0, limit: 2);
      expect(first.albums.map((a) => a.id), ['a1', 'a2']);
      expect(first.hasMore, true);
      final second = await service.fetchAlbumsPage(offset: 2, limit: 2);
      expect(second.albums.map((a) => a.id), ['a3']);
      expect(second.hasMore, false);
      expect(requests[0].queryParameters['Limit'], '2');
      expect(requests[0].queryParameters['StartIndex'], '0');
      expect(requests[1].queryParameters['StartIndex'], '2');

      // Without a total count, a full page means there may be more.
      final noTotal = await createService(
        client: MockClient((request) async {
          if (request.url.path == '/rest/ping.view') {
            return http.Response('not found', 404);
          }
          if (request.url.path == '/Users/AuthenticateByName') {
            return jsonResponse({
              'User': {'Id': 'user-1'},
              'AccessToken': 'tok-abc',
            });
          }
          return jsonResponse({
            'Items': [
              {'Id': 'b1', 'Name': 'One'},
              {'Id': 'b2', 'Name': 'Two'},
            ],
          });
        }),
      );
      await noTotal.connect(
        serverUrl: 'https://jelly.test',
        username: 'lester',
        password: 'secret',
      );
      final page = await noTotal.fetchAlbumsPage(offset: 0, limit: 2);
      expect(page.albums.length, 2);
      expect(page.hasMore, true);
    });

    test('reads artists and their albums', () async {
      final requests = <Uri>[];
      final service = await loggedInJellyfin((request) async {
        requests.add(request.url);
        final params = request.url.queryParameters;
        if (params['IncludeItemTypes'] == 'MusicArtist') {
          expect(params['Recursive'], 'true');
          expect(params['SortBy'], 'SortName');
          return jsonResponse({
            'Items': [
              {
                'Id': 'ar-1',
                'Name': 'The Tests',
                'AlbumCount': 2,
                'ImageTags': {'Primary': 'tag'},
              },
              {'Id': 'ar-2', 'Name': 'No Art', 'ChildCount': 1},
              {'Id': '', 'Name': 'Broken'},
              'junk',
            ],
          });
        }
        expect(params['IncludeItemTypes'], 'MusicAlbum');
        expect(params['ArtistIds'], 'ar-1');
        expect(params['Recursive'], 'true');
        return jsonResponse({
          'Items': [
            {
              'Id': 'alb-1',
              'Name': 'Blue Album',
              'AlbumArtist': 'The Tests',
              'ChildCount': 2,
            },
          ],
        });
      });

      final artists = await service.fetchArtists();
      expect(artists.length, 2);
      expect(artists.first.id, 'ar-1');
      expect(artists.first.name, 'The Tests');
      expect(artists.first.albumCount, 2);
      expect(
        Uri.parse(artists.first.imageUrl!).path,
        '/Items/ar-1/Images/Primary',
      );
      expect(artists[1].albumCount, 1);
      expect(artists[1].imageUrl, isNull);

      final albums = await service.fetchArtistAlbums('ar-1');
      expect(albums.length, 1);
      expect(albums.single.id, 'alb-1');
      expect(albums.single.artist, 'The Tests');
      await expectLater(
        service.fetchArtistAlbums('  '),
        throwsA(isA<RemoteMusicException>()),
      );
      expect(requests.length, 2);
    });

    test('reads playlists and playlist tracks', () async {
      final service = await loggedInJellyfin((request) async {
        final params = request.url.queryParameters;
        if (request.url.path == '/Items') {
          expect(params['IncludeItemTypes'], 'Playlist');
          expect(params['Recursive'], 'true');
          return jsonResponse({
            'Items': [
              {
                'Id': 'pl-1',
                'Name': 'Road Trip',
                'ChildCount': 2,
                'ImageTags': {'Primary': 'tag'},
              },
              {'Id': '', 'Name': 'Broken'},
            ],
          });
        }
        expect(request.url.path, '/Playlists/pl-1/Items');
        expect(params['userId'], 'user-1');
        expect(params['StartIndex'], '0');
        return jsonResponse({
          'TotalRecordCount': 2,
          'Items': [
            {
              'Id': 'trk-1',
              'Name': 'First Song',
              'Artists': ['The Tests'],
              'Album': 'Blue Album',
              'AlbumId': 'alb-1',
              'RunTimeTicks': 1850000000,
            },
            {'Id': 'trk-2', 'Name': 'Second Song', 'AlbumArtist': 'The Tests'},
            {'Id': '', 'Name': 'Bad'},
          ],
        });
      });

      final playlists = await service.fetchPlaylists();
      expect(playlists.length, 1);
      expect(playlists.single.id, 'pl-1');
      expect(playlists.single.name, 'Road Trip');
      expect(playlists.single.songCount, 2);
      expect(
        Uri.parse(playlists.single.coverUrl!).path,
        '/Items/pl-1/Images/Primary',
      );

      final tracks = await service.fetchPlaylistTracks('pl-1');
      expect(tracks.length, 2);
      expect(tracks.first.id, 'trk-1');
      expect(tracks.first.title, 'First Song');
      expect(tracks.first.artist, 'The Tests');
      expect(tracks.first.albumName, 'Blue Album');
      expect(tracks.first.albumId, 'alb-1');
      expect(tracks.first.duration, const Duration(seconds: 185));
      expect(tracks[1].artist, 'The Tests');
      expect(tracks[1].albumId, '');
      await expectLater(
        service.fetchPlaylistTracks(''),
        throwsA(isA<RemoteMusicException>()),
      );
    });
  });

  group('Subsonic artists, playlists and paging', () {
    Future<RemoteMusicService> loggedInSubsonic(
      Future<http.Response> Function(http.Request request) handler,
    ) async {
      final service = await createService(
        client: MockClient((request) async {
          if (request.url.path == '/rest/ping.view') {
            return jsonResponse(subsonicOk({}));
          }
          return handler(request);
        }),
      );
      await service.connect(
        serverUrl: 'https://music.test',
        username: 'lester',
        password: 'secret',
      );
      return service;
    }

    test('pages albums with offset and limit', () async {
      final requests = <Uri>[];
      final service = await loggedInSubsonic((request) async {
        requests.add(request.url);
        final offset = int.parse(request.url.queryParameters['offset']!);
        if (offset == 0) {
          return jsonResponse(
            subsonicOk({
              'albumList2': {
                'album': [
                  {'id': 'a1', 'name': 'Album 1'},
                  {'id': 'a2', 'name': 'Album 2'},
                ],
              },
            }),
          );
        }
        return jsonResponse(
          subsonicOk({
            'albumList2': {
              'album': [
                {'id': 'a3', 'name': 'Album 3'},
              ],
            },
          }),
        );
      });

      final first = await service.fetchAlbumsPage(offset: 0, limit: 2);
      expect(first.albums.map((a) => a.id), ['a1', 'a2']);
      expect(first.hasMore, true);
      final second = await service.fetchAlbumsPage(offset: 2, limit: 2);
      expect(second.albums.map((a) => a.id), ['a3']);
      expect(second.hasMore, false);
      expect(requests[0].queryParameters['size'], '2');
      expect(requests[0].queryParameters['offset'], '0');
      expect(requests[1].queryParameters['offset'], '2');
    });

    test('reads artists and their albums', () async {
      final service = await loggedInSubsonic((request) async {
        if (request.url.path == '/rest/getArtists.view') {
          return jsonResponse(
            subsonicOk({
              'artists': {
                'index': [
                  {
                    'name': 'T',
                    'artist': [
                      {'id': 'ar-1', 'name': 'The Tests', 'albumCount': 2},
                      {'id': '', 'name': 'Broken'},
                      {'id': 'ar-3', 'name': '  '},
                      'junk',
                    ],
                  },
                  'broken',
                ],
              },
            }),
          );
        }
        expect(request.url.path, '/rest/getArtist.view');
        expect(request.url.queryParameters['id'], 'ar-1');
        return jsonResponse(
          subsonicOk({
            'artist': {
              'id': 'ar-1',
              'name': 'The Tests',
              'album': [
                {
                  'id': 'alb-1',
                  'name': 'Blue Album',
                  'artist': 'The Tests',
                  'songCount': 2,
                },
                {'id': 'bad'},
              ],
            },
          }),
        );
      });

      final artists = await service.fetchArtists();
      expect(artists.length, 1);
      expect(artists.single.id, 'ar-1');
      expect(artists.single.name, 'The Tests');
      expect(artists.single.albumCount, 2);
      expect(artists.single.imageUrl, isNull);

      final albums = await service.fetchArtistAlbums('ar-1');
      expect(albums.length, 1);
      expect(albums.single.id, 'alb-1');
      expect(albums.single.name, 'Blue Album');
      await expectLater(
        service.fetchArtistAlbums(''),
        throwsA(isA<RemoteMusicException>()),
      );
    });

    test('reads playlists and playlist tracks', () async {
      final service = await loggedInSubsonic((request) async {
        if (request.url.path == '/rest/getPlaylists.view') {
          return jsonResponse(
            subsonicOk({
              'playlists': {
                'playlist': [
                  {
                    'id': 'pl-1',
                    'name': 'Road Trip',
                    'songCount': 2,
                    'coverArt': 'cov-pl',
                  },
                  {'id': '', 'name': 'Broken'},
                ],
              },
            }),
          );
        }
        expect(request.url.path, '/rest/getPlaylist.view');
        expect(request.url.queryParameters['id'], 'pl-1');
        return jsonResponse(
          subsonicOk({
            'playlist': {
              'id': 'pl-1',
              'name': 'Road Trip',
              'entry': [
                {
                  'id': 's-1',
                  'title': 'First Song',
                  'artist': 'The Tests',
                  'album': 'Blue Album',
                  'albumId': 'alb-1',
                  'duration': 185,
                  'coverArt': 'cov-1',
                },
                {'id': 's-2', 'title': 'Second Song', 'duration': 0},
                {'id': '', 'title': 'Bad'},
                'junk',
              ],
            },
          }),
        );
      });

      final playlists = await service.fetchPlaylists();
      expect(playlists.length, 1);
      expect(playlists.single.id, 'pl-1');
      expect(playlists.single.name, 'Road Trip');
      expect(playlists.single.songCount, 2);
      expect(
        Uri.parse(playlists.single.coverUrl!).queryParameters['id'],
        'cov-pl',
      );

      final tracks = await service.fetchPlaylistTracks('pl-1');
      expect(tracks.length, 2);
      expect(tracks.first.id, 's-1');
      expect(tracks.first.title, 'First Song');
      expect(tracks.first.artist, 'The Tests');
      expect(tracks.first.albumName, 'Blue Album');
      expect(tracks.first.albumId, 'alb-1');
      expect(tracks.first.duration, const Duration(seconds: 185));
      expect(tracks.first.coverUrl, contains('getCoverArt.view'));
      expect(tracks[1].title, 'Second Song');
      expect(tracks[1].albumName, 'Road Trip');
      expect(tracks[1].coverUrl, isNull);
      expect(tracks[1].duration, isNull);
      await expectLater(
        service.fetchPlaylistTracks('  '),
        throwsA(isA<RemoteMusicException>()),
      );
    });
  });
}
