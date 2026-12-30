import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/screens/browse/browse_page.dart';
import 'package:gyawun/screens/chip/chip_page.dart';
import 'package:gyawun/screens/home/home_page.dart';
import 'package:gyawun/screens/library/downloads/downloading/downloading_page.dart';
import 'package:gyawun/screens/library/downloads/downloads_page.dart';
import 'package:gyawun/screens/library/downloads/playlist/download_playlist_page.dart';
import 'package:gyawun/screens/library/downloads/storage/download_storage_page.dart';
import 'package:gyawun/screens/library/favourites/favourites_page.dart';
import 'package:gyawun/screens/library/history/history_page.dart';
import 'package:gyawun/screens/library/health/library_health_page.dart';
import 'package:gyawun/screens/library/library_page.dart';
import 'package:gyawun/screens/library/local/local_music_page.dart';
import 'package:gyawun/screens/library/online/online_music_page.dart';
import 'package:gyawun/screens/library/remote/remote_music_page.dart';
import 'package:gyawun/screens/library/playlist/playlist_details_page.dart';
import 'package:gyawun/screens/player/player_page.dart';
import 'package:gyawun/screens/radio/radio_page.dart';
import 'package:gyawun/screens/search/search_page.dart';
import 'package:gyawun/screens/settings/about/about_page.dart';
import 'package:gyawun/screens/settings/appearance/appearance_page.dart';
import 'package:gyawun/screens/settings/backup_storage/backup_storage_page.dart';
import 'package:gyawun/screens/settings/lastfm/lastfm_page.dart';
import 'package:gyawun/screens/settings/player/equalizer/equalizer_page.dart';
import 'package:gyawun/screens/settings/player/player_settings_page.dart';
import 'package:gyawun/screens/settings/privacy/privacy_page.dart';
import 'package:gyawun/screens/settings/problems/recent_problems_page.dart';
import 'package:gyawun/screens/settings/services/yt_music/yt_music_page.dart';
import 'package:gyawun/screens/settings/settings_page.dart';
import 'package:gyawun/screens/shell/app_shell.dart';
import 'package:gyawun/services/bottom_message.dart';
import 'package:gyawun/services/remote_music_service.dart';

GoRouter router = GoRouter(
  navigatorKey: appNavigatorKey,
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (context, state, child) => child,
      routes: [
        StatefulShellRoute(
          branches: branches,
          builder: (context, state, navigationShell) => AppShell(
            navigationShell: navigationShell,
          ),
          navigatorContainerBuilder: (context, navigationShell, children) =>
              MyPageView(
            currentIndex: navigationShell.currentIndex,
            children: children,
          ),
        ),
        GoRoute(
          path: '/player',
          pageBuilder: (context, state) {
            final videoId = state.extra as String?;
            return CustomTransitionPage(
              key: state.pageKey,
              child: PlayerPage(videoId: videoId),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                const begin = Offset(0.0, 1.0);
                const end = Offset.zero;
                final curve = Curves.ease;
                final tween = Tween(begin: begin, end: end)
                    .chain(CurveTween(curve: curve));
                return SlideTransition(
                  position: animation.drive(tween),
                  child: child,
                );
              },
            );
          },
        ),
      ],
    ),
  ],
);

List<StatefulShellBranch> branches = [
  StatefulShellBranch(
    routes: [
      GoRoute(
          path: '/',
          builder: (context, state) => const HomePage(),
          routes: [
            GoRoute(
              path: 'chip',
              builder: (context, state) {
                Map<String, dynamic> args = state.extra as Map<String, dynamic>;
                return ChipPage(
                  title: args['title'] ?? '',
                  endpoint: args['endpoint'] ?? {},
                  searchQuery: args['searchQuery'] as String?,
                );
              },
            ),
            GoRoute(
              path: 'browse',
              builder: (context, state) {
                final args = state.extra as Map<String, dynamic>? ?? {};
                return BrowsePage(
                  endpoint: args['endpoint'] as Map<String, dynamic>,
                  isMore: args['isMore'] as bool? ?? false,
                );
              },
            ),
            GoRoute(
              path: 'search',
              builder: (context, state) => const SearchPage(),
            ),
          ]),
    ],
  ),
  StatefulShellBranch(routes: [
    GoRoute(
      path: '/library',
      builder: (context, state) => const LibraryPage(),
      routes: [
        GoRoute(
          path: 'favourites',
          builder: (context, state) => const FavouritesPage(),
        ),
        GoRoute(
          path: 'downloads',
          builder: (context, state) => const DownloadsPage(),
          routes: [
            GoRoute(
              path: 'download_playlist',
              builder: (context, state) {
                final args = state.extra as Map<String, dynamic>;
                return DownloadPlaylistPage(
                  playlistId: args['playlistId'] as String,
                );
              },
            ),
            GoRoute(
              path: 'downloading',
              builder: (context, state) => const DownloadingPage(),
            ),
            GoRoute(
              path: 'storage',
              builder: (context, state) => const DownloadStoragePage(),
            ),
          ],
        ),
        GoRoute(
          path: 'local',
          builder: (context, state) => const LocalMusicPage(),
        ),
        GoRoute(
          path: 'online',
          builder: (context, state) => const OnlineMusicPage(),
        ),
        GoRoute(
          path: 'remote',
          builder: (context, state) => const RemoteMusicPage(),
          routes: [
            GoRoute(
              path: 'album',
              builder: (context, state) {
                final album = state.extra as RemoteAlbum;
                return RemoteAlbumPage(album: album);
              },
            ),
            GoRoute(
              path: 'artist',
              builder: (context, state) {
                final artist = state.extra as RemoteArtist;
                return RemoteArtistPage(artist: artist);
              },
            ),
            GoRoute(
              path: 'playlist',
              builder: (context, state) {
                final playlist = state.extra as RemotePlaylist;
                return RemotePlaylistPage(playlist: playlist);
              },
            ),
          ],
        ),
        GoRoute(
          path: 'history',
          builder: (context, state) => const HistoryPage(),
        ),
        GoRoute(
          path: 'health',
          builder: (context, state) => const LibraryHealthPage(),
        ),
        GoRoute(
          path: 'playlist_details',
          builder: (context, state) {
            final args = state.extra as Map<String, dynamic>;
            return PlaylistDetailsPage(
              playlistkey: args['playlistkey'] as String,
            );
          },
        ),
      ],
    ),
  ]),
  StatefulShellBranch(routes: [
    GoRoute(path: '/radio', builder: (context, state) => const RadioPage()),
  ]),
  StatefulShellBranch(routes: [
    GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
        routes: [
          GoRoute(
            path: 'appearance',
            builder: (context, state) => const AppearancePage(),
          ),
          GoRoute(
              path: 'player',
              builder: (context, state) => const PlayerSettingsPage(),
              routes: [
                GoRoute(
                  path: 'equalizer',
                  builder: (context, state) => const EqualizerPage(),
                )
              ]),
          GoRoute(
            path: 'services/ytmusic',
            builder: (context, state) => const YTMusicPage(),
          ),
          GoRoute(
            path: 'lastfm',
            builder: (context, state) => const LastFmPage(),
          ),
          GoRoute(
            path: 'backup_storage',
            builder: (context, state) => const BackupStoragePage(),
          ),
          GoRoute(
            path: 'privacy',
            builder: (context, state) => const PrivacyPage(),
          ),
          GoRoute(
            path: 'about',
            builder: (context, state) => const AboutPage(),
          ),
          GoRoute(
            path: 'problems',
            builder: (context, state) => const RecentProblemsPage(),
          ),
        ]),
  ])
];

class MyPageView extends StatefulWidget {
  final int currentIndex;
  final List<Widget> children;

  const MyPageView(
      {super.key, required this.currentIndex, required this.children});

  @override
  MyPageViewState createState() => MyPageViewState();
}

class MyPageViewState extends State<MyPageView> {
  final PageController controller = PageController(initialPage: 0);

  @override
  void initState() {
    super.initState();
  }

  @override
  void didUpdateWidget(covariant MyPageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      controller.animateToPage(widget.currentIndex,
          duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageView(
      scrollDirection:
          (Platform.isWindows || MediaQuery.of(context).size.width >= 450)
              ? Axis.vertical
              : Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      controller: controller,
      children: widget.children,
    );
  }
}
