import 'dart:async';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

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
import 'services/app_logger.dart';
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
import 'services/online_music_service.dart';
import 'services/playlist_import_service.dart';
import 'services/radio_service.dart';
import 'services/remote_music_service.dart';
import 'services/settings_manager.dart';
import 'services/yt_audio_stream.dart';
import 'utils/router.dart';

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
  if (Platform.isLinux) {
    try {
      await JustAudioBackground.init(
        androidNotificationChannelId: 'app.musicjester.audio',
        androidNotificationChannelName: 'Audio playback',
        androidNotificationOngoing: true,
      );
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
    await createAudioStreamServer();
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
    await RemoteMusicService.create(),
  );
  GetIt.I.registerSingleton<OnlineMusicService>(
    OnlineMusicService(jamendoClientId: () => settingsManager.jamendoClientId),
  );
  GetIt.I.registerSingleton<PlaylistImportService>(PlaylistImportService());
  GetIt.I.registerSingleton<LastFmService>(await LastFmService.create());

  final ytConfig = await getYtConfig(settingsManager);
  YTMusic ytMusic = YTMusic(config: ytConfig!);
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
  if (Platform.isLinux || Platform.isWindows) {
    DesktopWindowService.instance.init(player: mediaPlayer);
  }

  androidAutoHandler?.attach(mediaPlayer);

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

class Gyawun extends StatelessWidget {
  const Gyawun({super.key});
  @override
  Widget build(BuildContext context) {
    final settings = context.select(
      (SettingsManager s) => (
        language: s.language['value']!,
        themeMode: s.themeMode,
        dynamicColors: s.dynamicColors,
        accentColor: s.accentColor,
        amoledBlack: s.amoledBlack,
      ),
    );
    return DynamicColorBuilder(
      builder: (lightScheme, darkScheme) {
        final primaryColor =
            (settings.dynamicColors && darkScheme != null
                ? darkScheme.primary
                : settings.accentColor) ??
            const Color(0xFF1DB954);
        final isPureBlack = settings.amoledBlack;
        final lightScheme = ColorScheme.fromSeed(seedColor: primaryColor);
        final appDarkScheme = ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.dark,
        ).copyWith(
          surface: isPureBlack ? Colors.black : const Color(0xFF121212),
          onSurface: Colors.white,
          onSurfaceVariant: const Color(0xFFB3B3B3),
          surfaceContainerLowest: isPureBlack
              ? Colors.black
              : const Color(0xFF0A0A0A),
          surfaceContainerLow: const Color(0xFF121212),
          surfaceContainer: const Color(0xFF1E1E1E),
          surfaceContainerHigh: const Color(0xFF282828),
          surfaceContainerHighest: const Color(0xFF333333),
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
              return ValueListenableBuilder<bool>(
                valueListenable: DesktopWindowService.instance.miniMode,
                builder: (context, mini, _) {
                  if (mini && DesktopWindowService.instance.supported) {
                    return const DesktopMiniPlayer();
                  }
                  return child ?? const SizedBox.shrink();
                },
              );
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
              base: AppTheme.light(primary: primaryColor),
            ),
            darkTheme: appDarkScheme.toM3EThemeData(
              base: AppTheme.dark(
                primary: primaryColor,
                isPureBlack: isPureBlack,
              ),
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

Future<YTConfig?>? getYtConfig(SettingsManager settingsManager) async {
  final visitorId = settingsManager.visitorId;
  final apiKey = settingsManager.apiKey;
  final clientName = settingsManager.clientName;
  final clientVersion = settingsManager.clientVersion;
  if (visitorId == null ||
      apiKey == null ||
      clientName == null ||
      clientVersion == null) {
    final config = await YTClient.getConfig();
    settingsManager.visitorId = visitorId ?? config?.visitorData;
    settingsManager.apiKey = apiKey ?? config?.apiKey;
    settingsManager.clientName = clientName ?? config?.clientName;
    settingsManager.clientVersion = clientVersion ?? config?.clientVersion;
    return config;
  } else {
    return YTConfig(
      visitorData: visitorId,
      language: settingsManager.language['value']!,
      location: settingsManager.location['value']!,
      apiKey: apiKey,
      clientName: clientName,
      clientVersion: clientVersion,
    );
  }
}
