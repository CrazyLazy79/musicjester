import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/screens/settings/services/yt_music/cubit/ytmusic_cubit.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:yt_music/ytmusic.dart';

class _FakeSettingsManager extends ChangeNotifier implements SettingsManager {
  @override
  Map<String, String> get location => const {'name': 'India', 'value': 'IN'};

  @override
  Map<String, String> get language => const {'name': 'English', 'value': 'en'};

  @override
  bool get autoDetectCountry => true;

  @override
  bool get countryMusicFirst => true;

  @override
  bool get autofetchSongs => true;

  @override
  AudioQuality get streamingQuality => AudioQuality.high;

  @override
  AudioQuality get downloadQuality => AudioQuality.high;

  @override
  bool get translateLyrics => false;

  @override
  bool get personalisedContent => true;

  @override
  String? get visitorId => null;

  @override
  List<Map<String, String>> get locations => const [];

  @override
  List<Map<String, String>> get languages => const [];

  @override
  List<AudioQuality> get audioQualities => const [
    AudioQuality.high,
    AudioQuality.low,
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeYTMusic implements YTMusic {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('YouTube Music settings open with an empty visitor id', () async {
    await GetIt.I.reset();
    GetIt.I.registerSingleton<SettingsManager>(_FakeSettingsManager());
    GetIt.I.registerSingleton<YTMusic>(_FakeYTMusic());

    final cubit = YTMusicCubit();
    addTearDown(() async {
      await cubit.close();
      await GetIt.I.reset();
    });

    expect(cubit.state.visitorId, '');
  });
}
