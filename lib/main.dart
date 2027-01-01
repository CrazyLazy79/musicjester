import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppExitResponse, PlatformDispatcher;

import 'package:audio_service/audio_service.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/themes/theme.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:m3e_collection/m3e_collection.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:yt_music/client.dart';
import 'package:yt_music/modals/yt_config.dart';
import 'package:yt_music/ytmusic.dart';

import 'generated/l10n.dart';
import 'screens/shell/widgets/desktop_mini_player.dart';
import 'services/android_auto_handler.dart';
import 'services/android_widget_service.dart';
import 'services/app_logger.dart';
import 'services/app_shutdown.dart';
import 'services/bottom_message.dart';
import 'services/download_manager.dart';
import 'services/desktop_window_service.dart';
import 'services/favourites_manager.dart';
import 'services/file_storage.dart';
import 'services/history_manager.dart';
import 'services/library.dart';
import 'services/lastfm_service.dart';
import 'services/local_music_service.dart';
import 'services/lyrics.dart';
import 'services/media_player.dart';
import 'services/network_status.dart';
import 'services/online_music_service.dart';
import 'services/playlist_import_service.dart';
import 'services/radio_service.dart';
import 'services/remote_music_service.dart';
import 'services/settings_manager.dart';
import 'services/yt_audio_stream.dart';
import 'services/ytmusic_config.dart';
import 'utils/router.dart';

StreamSubscription<dynamic>? _mprisStopSubscription;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppLogger.init();
  FlutterError.onError = (details) {
    AppLogger.error(
      'flutter',
      details.exceptionAsString(),
      error: details.exception,
      stackTrace: details.stack,
    );
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.error(
      'platform',
      'Unhandled error',
      error: error,
      stackTrace: stack,
    );
    return false;
  };

  if (Platform.isWindows || Platform.isLinux) {
    JustAudioMediaKit.ensureInitialized();
    JustAudioMediaKit.bufferSize = 8 * 1024 * 1024;
    JustAudioMediaKit.title = 'Music Jester';
    JustAudioMediaKit.prefetchPlaylist = true;
    JustAudioMediaKit.pitch = true;
  }

  // On Linux this registers the MPRIS service, so desktop media keys work.
  // On Android a custom handler adds Android Auto browsing to the service.
  MusicJesterAudioHandler? androidAutoHandler;
  var backgroundAudioReady = false;
  if (Platform.isLinux) {
    try {
      await JustAudioBackground.init(
        androidNotificationChannelId: 'app.musicjester.audio',
        androidNotificationChannelName: 'Audio playback',
        androidNotificationOngoing: true,
      );
      backgroundAudioReady = true;
    } catch (e, s) {
      AppLogger.error(
        'playback',
        'Could not start background audio service',
        error: e,
        stackTrace: s,
      );
    }
  } else if (Platform.isAndroid) {
    try {
      androidAutoHandler = await AudioService.init(
        builder: () => MusicJesterAudioHandler(),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'app.musicjester.audio',
          androidNotificationChannelName: 'Audio playback',
          androidNotificationOngoing: true,
          androidBrowsableRootExtras: {
            'android.media.browse.CONTENT_STYLE_SUPPORTED': true,
            'android.media.browse.CONTENT_STYLE_BROWSABLE_HINT': 1,
            'android.media.browse.CONTENT_STYLE_PLAYABLE_HINT': 2,
          },
        ),
      );
    } catch (e, s) {
      AppLogger.error(
        'playback',
        'Could not start background audio service',
        error: e,
        stackTrace: s,
      );
    }
  }
  await initialiseHive();
  try {
    final audioServer = await createAudioStreamServer();
    GetIt.I.registerSingleton<AudioStreamServer>(audioServer);
  } catch (e, s) {
    AppLogger.error(
      'stream',
      'Could not start the audio stream server',
      error: e,
      stackTrace: s,
    );
  }
  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.edgeToEdge,
    overlays: [SystemUiOverlay.top],
  );

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  SettingsManager settingsManager = await SettingsManager.create();
  if (Platform.isWindows || Platform.isLinux) {
    // Gapless playback on desktop uses libmpv's playlist prefetch. The player
    // reads this value when it is created, so a change applies after restart.
    JustAudioMediaKit.prefetchPlaylist = settingsManager.gaplessPlayback;
  }
  GetIt.I.registerSingleton<SettingsManager>(settingsManager);
  GetIt.I.registerSingleton<RadioService>(
    RadioService(
      baseUrl:
          Platform.environment['MUSIC_JESTER_RADIO_URL'] ??
          RadioService.defaultBaseUrl,
    ),
  );
  GetIt.I.registerSingleton<RemoteMusicService>(
    await RemoteMusicService.create(secretBox: settingsManager.secretBox),
  );
  GetIt.I.registerSingleton<OnlineMusicService>(
    OnlineMusicService(jamendoClientId: () => settingsManager.jamendoClientId),
  );
  GetIt.I.registerSingleton<PlaylistImportService>(PlaylistImportService());
  GetIt.I.registerSingleton<LastFmService>(await LastFmService.create());

  final ytConfig = await getYtConfig(settingsManager);
  YTMusic ytMusic = YTMusic(config: ytConfig);
  GetIt.I.registerSingleton<YTMusic>(ytMusic);

  final GlobalKey<NavigatorState> panelKey = GlobalKey<NavigatorState>();
  GetIt.I.registerSingleton(panelKey);

  FileStorage fileStorage = await FileStorage.create();
  GetIt.I.registerSingleton<FileStorage>(fileStorage);

  LibraryService libraryService = await LibraryService.create();
  GetIt.I.registerSingleton<LibraryService>(libraryService);

  DownloadManager downloadManager = await DownloadManager.create();
  GetIt.I.registerSingleton<DownloadManager>(downloadManager);

  LocalMusicService localMusicService = await LocalMusicService.create();
  GetIt.I.registerSingleton<LocalMusicService>(localMusicService);
  unawaited(localMusicService.startAutoRefresh());

  HistoryManager historyManager = await HistoryManager.create();
  GetIt.I.registerSingleton<HistoryManager>(historyManager);

  GetIt.I.registerSingleton<Lyrics>(Lyrics());

  FavouritesManager favouritesManager = await FavouritesManager.create();
  GetIt.I.registerSingleton<FavouritesManager>(favouritesManager);

  MediaPlayer mediaPlayer = MediaPlayer();
  GetIt.I.registerSingleton<MediaPlayer>(mediaPlayer);
  if (Platform.isLinux && backgroundAudioReady) {
    // MPRIS Stop arrives as a custom action. Stop the app player so the
    // queue, UI and MPRIS state stay in sync.
    _mprisStopSubscription = JustAudioBackground.customEvents.listen((event) {
      if (event == 'mprisStop') unawaited(mediaPlayer.stop());
    });
  }
  AndroidWidgetService.attach(mediaPlayer);
  if (Platform.isLinux || Platform.isWindows) {
    DesktopWindowService.instance.init(player: mediaPlayer);
  }

  androidAutoHandler?.attach(mediaPlayer);

  AppLifecycleListener(
    onResume: () => unawaited(NetworkStatus.refreshAfterAppResume()),
    onDetach: () => unawaited(_closeAppServices()),
    onExitRequested: () async {
      await _closeAppServices();
      return AppExitResponse.exit;
    },
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => settingsManager),
        ChangeNotifierProvider(create: (_) => mediaPlayer),
        ChangeNotifierProvider(create: (_) => libraryService),
      ],
      child: const Gyawun(),
    ),
  );
}

final AppShutdown _appShutdown = AppShutdown([
  (
    'mpris',
    () async {
      await _mprisStopSubscription?.cancel();
      _mprisStopSubscription = null;
    },
  ),
  (
    'playback',
    () async {
      if (GetIt.I.isRegistered<MediaPlayer>()) {
        await GetIt.I<MediaPlayer>().close();
      }
    },
  ),
  (
    'stream',
    () async {
      if (GetIt.I.isRegistered<AudioStreamServer>()) {
        await GetIt.I<AudioStreamServer>().close();
      }
    },
  ),
  (
    'radio',
    () {
      if (GetIt.I.isRegistered<RadioService>()) {
        GetIt.I<RadioService>().dispose();
      }
    },
  ),
  (
    'lastfm',
    () async {
      if (GetIt.I.isRegistered<LastFmService>()) {
        await GetIt.I<LastFmService>().dispose();
      }
    },
  ),
  (
    'local',
    () {
      if (GetIt.I.isRegistered<LocalMusicService>()) {
        GetIt.I<LocalMusicService>().dispose();
      }
    },
  ),
]);

Future<void> _closeAppServices() => _appShutdown.close();

class Gyawun extends StatelessWidget {
  const Gyawun({super.key});
  @override
  Widget build(BuildContext context) {
    final settings = context.select(
      (SettingsManager s) => (
        language: s.language['value']!,
        themeMode: s.themeMode,
        themePreset: s.themePreset,
        dynamicColors: s.dynamicColors,
        accentColor: s.accentColor,
        amoledBlack: s.amoledBlack,
      ),
    );
    return DynamicColorBuilder(
      builder: (lightScheme, darkScheme) {
        final preset = settings.themePreset;
        final primaryColor = (settings.dynamicColors && darkScheme != null
            ? darkScheme.primary
            : settings.accentColor ?? preset.seedColor);
        final isPureBlack = settings.amoledBlack;
        final lightScheme = ColorScheme.fromSeed(seedColor: primaryColor);
        final appDarkScheme = preset.darkScheme(
          primary: primaryColor,
          pureBlack: isPureBlack,
        );
        return Shortcuts(
          shortcuts: <LogicalKeySet, Intent>{
            LogicalKeySet(LogicalKeyboardKey.select): const ActivateIntent(),
          },
          child: MaterialApp.router(
            title: 'Music Jester',
            scaffoldMessengerKey: appMessengerKey,
            routerConfig: router,
            builder: (context, child) {
              return MiniPlayerHost(child: child ?? const SizedBox.shrink());
            },
            locale: Locale(settings.language),
            localizationsDelegates: const [
              S.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            supportedLocales: S.delegate.supportedLocales,
            debugShowCheckedModeBanner: false,
            themeMode: settings.themeMode,
            theme: lightScheme.toM3EThemeData(
              base: AppTheme.light(lightScheme),
            ),
            darkTheme: appDarkScheme.toM3EThemeData(
              base: AppTheme.dark(appDarkScheme, isPureBlack: isPureBlack),
            ),
          ),
        );
      },
    );
  }
}

Future<void> initialiseHive() async {
  String? applicationDataDirectoryPath;
  if (Platform.isWindows || Platform.isLinux) {
    applicationDataDirectoryPath =
        "${(await getApplicationSupportDirectory()).path}/database";
  }
  await Hive.initFlutter(applicationDataDirectoryPath);
}

Future<YTConfig> getYtConfig(SettingsManager settingsManager) async {
  final language = settingsManager.language['value'] ?? 'en';
  final location = settingsManager.location['value'] ?? 'US';
  final visitorId = settingsManager.visitorId;
  final apiKey = settingsManager.apiKey;
  final clientName = settingsManager.clientName;
  final clientVersion = settingsManager.clientVersion;
  String? nonEmpty(String? first, String? second) =>
      first != null && first.isNotEmpty ? first : second;
  YTConfig? config;
  final hasStored = [
    visitorId,
    apiKey,
    clientName,
    clientVersion,
  ].every((value) => value != null && value.isNotEmpty);
  if (!hasStored) {
    try {
      config = await YTClient.getConfig();
    } catch (_) {
      config = null;
    }
    if (config != null) {
      settingsManager.visitorId = nonEmpty(visitorId, config.visitorData);
      settingsManager.apiKey = nonEmpty(apiKey, config.apiKey);
      settingsManager.clientName = nonEmpty(clientName, config.clientName);
      settingsManager.clientVersion = nonEmpty(
        clientVersion,
        config.clientVersion,
      );
    }
  }
  // A first start without network has no client values yet. The app still
  // opens, and Home loads the values when the network returns.
  return buildYTConfig(
    language: language,
    location: location,
    visitorData: nonEmpty(visitorId, config?.visitorData),
    apiKey: nonEmpty(apiKey, config?.apiKey),
    clientName: nonEmpty(clientName, config?.clientName),
    clientVersion: nonEmpty(clientVersion, config?.clientVersion),
  );
}
