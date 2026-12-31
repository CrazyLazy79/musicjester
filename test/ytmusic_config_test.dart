import 'package:flutter_test/flutter_test.dart';
import 'package:gyawun/services/ytmusic_config.dart';
import 'package:yt_music/client.dart';
import 'package:yt_music/yt_music.dart';

void main() {
  test('builds a usable config without network values', () {
    final config = buildYTConfig(language: 'en', location: 'IN');
    expect(config.visitorData, '');
    expect(config.apiKey, '');
    expect(config.clientName, 'WEB_REMIX');
    expect(config.language, 'en');
    expect(config.location, 'IN');
    expect(hasCompleteYTMusicConfig(config), false);
    final music = YTMusic(config: config);
    final client = music.context['context']['client'] as Map;
    expect(client['gl'], 'IN');
    expect(client['hl'], 'en');
    expect(client['clientVersion'], isNotEmpty);
  });

  test('reports a complete config only with every request value', () {
    final complete = YTConfig(
      visitorData: 'v',
      language: 'en',
      location: 'US',
      apiKey: 'k',
      clientName: 'WEB_REMIX',
      clientVersion: '1',
    );
    expect(hasCompleteYTMusicConfig(complete), true);
    expect(hasCompleteYTMusicConfig(complete.copyWith(apiKey: '')), false);
    expect(hasCompleteYTMusicConfig(complete.copyWith(visitorData: '')), false);
  });

  test('updates the API key parameter with the config', () {
    final music = YTMusic(
      config: buildYTConfig(language: 'en', location: 'US', apiKey: 'old'),
    );
    updateYTMusicConfig(music, apiKey: 'new-key', location: 'IN');
    expect(music.config.apiKey, 'new-key');
    final client = music.context['context']['client'] as Map;
    expect(client['gl'], 'IN');
    expect(YTClient.ytmParams, '?alt=json&key=new-key');
  });
}
