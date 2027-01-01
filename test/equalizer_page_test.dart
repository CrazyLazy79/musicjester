import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/screens/settings/player/equalizer/equalizer_page.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/settings_manager.dart';

class _FakeSettingsManager extends ChangeNotifier implements SettingsManager {
  @override
  bool equalizerEnabled = false;

  bool _loudnessEnabled = false;

  @override
  bool get loudnessEnabled => _loudnessEnabled;

  @override
  set loudnessEnabled(dynamic value) {
    _loudnessEnabled = value == true;
  }

  @override
  double loudnessTargetGain = 0.0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMediaPlayer extends ChangeNotifier implements MediaPlayer {
  _FakeMediaPlayer({required this.supported, this.parameters = const {}});

  final bool supported;
  final Map parameters;

  @override
  bool get supportsEqualizer => supported;

  @override
  Future<Map> getEqualizerParameters() async => parameters;

  @override
  Future<void> setEqualizerEnabled(bool value) async {}

  @override
  Future<void> setEqualizerBandGain(int bandIndex, double gain) async {}

  @override
  Future<void> setLoudnessEnabled(bool value) async {}

  @override
  Future<void> setLoudnessTargetGain(double value) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _app() {
  return MaterialApp(
    locale: const Locale('en'),
    supportedLocales: S.delegate.supportedLocales,
    localizationsDelegates: const [
      S.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    theme: ThemeData.dark(useMaterial3: true),
    home: const EqualizerPage(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() async {
    await GetIt.I.reset();
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  testWidgets('desktop without an equalizer shows loudness without crashing', (
    tester,
  ) async {
    GetIt.I.registerSingleton<SettingsManager>(_FakeSettingsManager());
    GetIt.I.registerSingleton<MediaPlayer>(
      _FakeMediaPlayer(
        supported: false,
        parameters: {
          'minDecibels': -15.0,
          'maxDecibels': 15.0,
          'bands': [
            {'index': 0, 'centerFrequency': 60.0, 'gain': 1.0},
          ],
        },
      ),
    );

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Enable Equalizer'), findsNothing);
    expect(find.text('Loudness Enhancer'), findsOneWidget);
  });

  testWidgets('broken equalizer parameters hide the controls', (tester) async {
    GetIt.I.registerSingleton<SettingsManager>(_FakeSettingsManager());
    GetIt.I.registerSingleton<MediaPlayer>(
      _FakeMediaPlayer(
        supported: true,
        parameters: {'minDecibels': null, 'maxDecibels': null, 'bands': null},
      ),
    );

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Enable Equalizer'), findsNothing);
  });

  testWidgets('valid equalizer parameters show the bands', (tester) async {
    final settings = _FakeSettingsManager()..equalizerEnabled = true;
    GetIt.I.registerSingleton<SettingsManager>(settings);
    GetIt.I.registerSingleton<MediaPlayer>(
      _FakeMediaPlayer(
        supported: true,
        parameters: {
          'minDecibels': -15.0,
          'maxDecibels': 15.0,
          'bands': [
            {'index': 0, 'centerFrequency': 60, 'gain': 2.0},
          ],
        },
      ),
    );

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Enable Equalizer'), findsOneWidget);
    expect(find.text('2.0'), findsOneWidget);
    expect(find.text('60 Hz'), findsOneWidget);
  });
}
