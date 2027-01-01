import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui';
import 'package:audio_video_progress_bar/audio_video_progress_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/screens/player/widgets/play_pause_button.dart';
import 'package:gyawun/utils/song_source.dart';
import 'package:gyawun/utils/song_thumbnail.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:provider/provider.dart';
import 'package:sliding_up_panel/sliding_up_panel.dart';
import 'package:text_scroll/text_scroll.dart';
import 'package:yt_music/ytmusic.dart';

import '../../generated/l10n.dart';
import '../../services/app_logger.dart';
import '../../services/bottom_message.dart';
import '../../services/download_manager.dart';
import '../../services/favourites_manager.dart';
import '../../services/media_player.dart';
import '../../services/vlc_player_service.dart';
import '../../themes/colors.dart';
import '../../themes/dark.dart';
import '../../themes/text_styles.dart';
import '../../utils/adaptive_widgets/adaptive_widgets.dart';
import '../../utils/bottom_modals.dart';
import 'widgets/lyrics_box.dart';
import 'widgets/queue_list.dart';

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key, this.videoId});
  final String? videoId;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

enum _PlayerLoadState { loading, ready, failed }

class _PlayerPageState extends State<PlayerPage> {
  late PanelController panelController;
  final GlobalKey<ScaffoldState> _key = GlobalKey();
  Color? color;
  ImageProvider? image;
  bool canPop = false;
  bool showLyrics = false;
  _PlayerLoadState _loadState = _PlayerLoadState.ready;
  int _loadRequestId = 0;
  late MediaItem? currentSong;

  @override
  void initState() {
    super.initState();
    panelController = PanelController();
    currentSong = GetIt.I<MediaPlayer>().currentSongNotifier.value;
    GetIt.I<MediaPlayer>().currentSongNotifier.addListener(songListener);
    if (widget.videoId != null) {
      _loadState = _PlayerLoadState.loading;
      _loadSong(widget.videoId!);
    }
  }

  Future<void> _loadSong(String videoId) async {
    final requestId = ++_loadRequestId;
    try {
      final song = await GetIt.I<YTMusic>().getSongDetails(videoId);
      if (!mounted || requestId != _loadRequestId) return;
      if (song == null) {
        setState(() => _loadState = _PlayerLoadState.failed);
        return;
      }
      final result = await GetIt.I<MediaPlayer>().playSong(song);
      if (!mounted || requestId != _loadRequestId) return;
      setState(() {
        _loadState = result == PlaySongResult.failed
            ? _PlayerLoadState.failed
            : _PlayerLoadState.ready;
      });
    } catch (e, s) {
      if (!mounted || requestId != _loadRequestId) return;
      AppLogger.error(
        'player',
        'Could not load shared song',
        error: e,
        stackTrace: s,
      );
      setState(() => _loadState = _PlayerLoadState.failed);
    }
  }

  void _retryLoad() {
    if (!mounted || widget.videoId == null) return;
    setState(() => _loadState = _PlayerLoadState.loading);
    _loadSong(widget.videoId!);
  }

  @override
  void dispose() {
    _loadRequestId++;
    GetIt.I<MediaPlayer>().currentSongNotifier.removeListener(songListener);
    super.dispose();
  }

  void songListener() {
    if (currentSong != GetIt.I<MediaPlayer>().currentSongNotifier.value) {
      if (mounted) {
        setState(() {
          currentSong = GetIt.I<MediaPlayer>().currentSongNotifier.value;
        });
      }
    }
  }

  void setShowLyrics() {
    if (mounted) {
      setState(() {
        showLyrics = !showLyrics;
      });
    }
  }

  Future<void> updateBackgroundColor(ImageProvider image) async {
    final c = await ColorScheme.fromImageProvider(provider: image);
    if (mounted) {
      setState(() {
        color = c.primary;
      });
    }
  }

  Widget _buildSongLoadState(BuildContext context) {
    if (_loadState == _PlayerLoadState.loading) {
      return const Center(child: AdaptiveProgressRing());
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 48),
                const SizedBox(height: 16),
                Text(
                  S.of(context).Could_Not_Load_Song,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 20),
                AdaptiveFilledButton(
                  onPressed: _retryLoad,
                  child: Text(S.of(context).Retry),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/');
                    }
                  },
                  child: Text(
                    S.of(context).Back,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  MaterialColor primaryWhite = const MaterialColor(0xFFFFFFFF, <int, Color>{
    50: Color(0xFFFFFFFF),
    100: Color(0xFFFFFFFF),
    200: Color(0xFFFFFFFF),
    300: Color(0xFFFFFFFF),
    400: Color(0xFFFFFFFF),
    500: Color(0xFFFFFFFF),
    600: Color(0xFFFFFFFF),
    700: Color(0xFFFFFFFF),
    800: Color(0xFFFFFFFF),
    900: Color(0xFFFFFFFF),
  });

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return Theme(
      data: darkTheme(
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryWhite,
          primary: primaryWhite,
          brightness: Brightness.dark,
        ),
      ),
      child: (widget.videoId != null && _loadState != _PlayerLoadState.ready)
          ? _buildSongLoadState(context)
          // ignore: deprecated_member_use
          : WillPopScope(
              onWillPop: () async {
                if (panelController.isAttached && panelController.isPanelOpen) {
                  await panelController.close();
                  return false;
                }
                return true;
              },
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: const SystemUiOverlayStyle(
                  statusBarBrightness: Brightness.dark,
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: Brightness.light,
                  systemNavigationBarColor: Colors.transparent,
                ),
                child: Container(
                  color: Colors.black,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeIn,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          (color ??
                                  Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerLow)
                              .withAlpha(200),
                          (color ??
                                  Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerLow)
                              .withAlpha(80),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Scaffold(
                      resizeToAvoidBottomInset: false,
                      appBar: PreferredSize(
                        preferredSize: AppBar().preferredSize,
                        child: AppBar(
                          backgroundColor: Colors.transparent,
                          surfaceTintColor: Colors.transparent,
                          elevation: 0,
                          iconTheme: const IconThemeData(color: Colors.white),
                          leading: AdaptiveIconButton(
                            tooltip: l10n.Close_Player,
                            onPressed: () {
                              context.pop();
                            },
                            icon: Icon(AdaptiveIcons.chevron_down),
                          ),
                          actions: [
                            AdaptiveIconButton(
                              tooltip: showLyrics
                                  ? l10n.Hide_Lyrics
                                  : l10n.Show_Lyrics,
                              onPressed: () {
                                setState(() {
                                  showLyrics = !showLyrics;
                                });
                              },
                              icon: Icon(AdaptiveIcons.lyrics),
                            ),
                            if (MediaQuery.of(context).size.width >
                                    MediaQuery.of(context).size.height ||
                                Platform.isWindows)
                              AdaptiveIconButton(
                                tooltip: l10n.Show_Queue,
                                onPressed: () {
                                  _key.currentState?.openEndDrawer();
                                },
                                icon: Icon(AdaptiveIcons.queue),
                              ),
                          ],
                        ),
                      ),
                      key: _key,
                      backgroundColor: Colors.transparent,
                      endDrawer:
                          MediaQuery.of(context).size.width >
                                  MediaQuery.of(context).size.height ||
                              Platform.isWindows
                          ? SizedBox(
                              width:
                                  min(400, MediaQuery.of(context).size.width) -
                                  50,
                              child: const QueueList(),
                            )
                          : null,
                      body: SizedBox(
                        width: double.maxFinite,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            EdgeInsets padding = MediaQuery.of(
                              context,
                            ).viewPadding;
                            double maxWidth =
                                constraints.maxWidth -
                                padding.left -
                                padding.right;
                            double maxHeight =
                                constraints.maxHeight -
                                padding.top -
                                padding.bottom;
                            if (maxWidth > maxHeight) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  Artwork(
                                    setShowLyrics: setShowLyrics,
                                    showLyrics: showLyrics,
                                    width: maxWidth / 2.3,
                                    song: currentSong,
                                    onImageReady: updateBackgroundColor,
                                  ),
                                  NameAndControls(
                                    song: currentSong,
                                    width: maxWidth - (maxWidth / 2.3),
                                    height: maxHeight,
                                    isRow: true,
                                  ),
                                ],
                              );
                            }
                            return Stack(
                              children: [
                                Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Artwork(
                                      setShowLyrics: setShowLyrics,
                                      showLyrics: showLyrics,
                                      width:
                                          min(maxWidth, maxHeight / 2.2) - 24,
                                      song: currentSong,
                                      onImageReady: updateBackgroundColor,
                                    ),
                                    NameAndControls(
                                      song: currentSong,
                                      width: maxWidth,
                                      height:
                                          maxHeight -
                                          min(maxWidth, maxHeight / 2.2) -
                                          24,
                                    ),
                                  ],
                                ),
                                SlidingUpPanel(
                                  controller: panelController,
                                  color: Colors.transparent,
                                  padding: EdgeInsets.zero,
                                  margin: EdgeInsets.zero,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(20),
                                    topRight: Radius.circular(20),
                                  ),
                                  boxShadow: const [],
                                  minHeight:
                                      50 +
                                      MediaQuery.of(context).viewPadding.bottom,
                                  panel: ClipRRect(
                                    borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(20),
                                      topRight: Radius.circular(20),
                                    ),
                                    child: Container(
                                      width: constraints.maxWidth,
                                      alignment: Alignment.center,
                                      decoration: const BoxDecoration(
                                        borderRadius: BorderRadius.only(
                                          topLeft: Radius.circular(20),
                                          topRight: Radius.circular(20),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          ClipRRect(
                                            child: BackdropFilter(
                                              filter: ImageFilter.blur(
                                                sigmaX: 3,
                                                sigmaY: 3,
                                              ),
                                              child: Container(
                                                height:
                                                    50 +
                                                    MediaQuery.of(
                                                      context,
                                                    ).viewPadding.bottom,
                                                width: double.maxFinite,
                                                decoration: BoxDecoration(
                                                  color: Theme.of(context)
                                                      .scaffoldBackgroundColor
                                                      .withAlpha(70),
                                                  borderRadius:
                                                      const BorderRadius.only(
                                                        topLeft:
                                                            Radius.circular(20),
                                                        topRight:
                                                            Radius.circular(20),
                                                      ),
                                                ),
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.max,
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Container(
                                                      height: 5,
                                                      width: 50,
                                                      decoration: BoxDecoration(
                                                        color: greyColor,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              20,
                                                            ),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      S.of(context).Next_Up,
                                                      style: textStyle(
                                                        context,
                                                        bold: true,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          const Expanded(child: QueueList()),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class Artwork extends StatelessWidget {
  const Artwork({
    this.song,
    required this.width,
    required this.showLyrics,
    required this.setShowLyrics,
    this.onImageReady,
    super.key,
  });
  final double width;
  final MediaItem? song;
  final bool showLyrics;
  final Function setShowLyrics;
  final void Function(ImageProvider)? onImageReady;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: width,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: song == null
            ? Icon(Icons.music_note, size: width * 0.5)
            : Padding(
                padding: MediaQuery.of(context).viewPadding,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return GestureDetector(
                      onTap: () {
                        setShowLyrics();
                      },
                      child: Center(
                        child: showLyrics
                            ? LyricsBox(
                                currentSong: song!,
                                size: Size(width, width),
                              )
                            : Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withAlpha(30),
                                      spreadRadius: 10,
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: SongThumbnail(
                                    song: song!.extras!,
                                    onImageReady: onImageReady,
                                  ),
                                ),
                              ),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

class NameAndControls extends StatelessWidget {
  const NameAndControls({
    this.song,
    required this.height,
    required this.width,
    this.isRow = false,
    super.key,
  });
  final double width;
  final double height;
  final MediaItem? song;
  final bool isRow;

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    MediaPlayer mediaPlayer = context.watch<MediaPlayer>();
    return SizedBox(
      height: height,
      width: width,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              mainAxisSize: MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                TextScroll(
                  song?.title ?? l10n.Unknown_Title,
                  key: Key(song?.title ?? 'Title'),
                  style: bigTextStyle(context, bold: true),
                  mode: TextScrollMode.endless,
                ),
                Text(
                  song?.artist ??
                      song?.album ??
                      song?.extras?['subtitle'] ??
                      '',
                  style: smallTextStyle(context),
                ),
              ],
            ),
            Column(
              mainAxisSize: MainAxisSize.max,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ValueListenableBuilder(
                  valueListenable: mediaPlayer.progressBarState,
                  builder: (context, ProgressBarState value, child) {
                    return ProgressBar(
                      progress: value.current,
                      total: value.total,
                      buffered: value.buffered,
                      barHeight: 3,
                      thumbRadius: 5,
                      onSeek: (value) => mediaPlayer.player.seek(value),
                    );
                  },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    if (songSourceOf(song?.extras).supportsFavourites)
                      ListenableBuilder(
                        listenable: GetIt.I<FavouritesManager>().listenable,
                        builder: (context, child) {
                          final favourite = GetIt.I<FavouritesManager>()
                              .isFavourite(song?.extras);
                          return AdaptiveIconButton(
                            tooltip: favourite
                                ? l10n.Remove_From_Favourites
                                : l10n.Add_To_Favourites,
                            icon: Icon(
                              favourite
                                  ? AdaptiveIcons.heart_fill
                                  : AdaptiveIcons.heart,
                              size: 30,
                            ),
                            onPressed: () async {
                              GetIt.I<FavouritesManager>().addOrRemove(
                                song?.extras,
                              );
                            },
                          );
                        },
                      ),
                    AdaptiveIconButton(
                      tooltip: l10n.Previous_Song,
                      onPressed: () {
                        mediaPlayer.player.seekToPrevious();
                      },
                      icon: Icon(AdaptiveIcons.skip_previous, size: 30),
                    ),
                    const PlayPauseButton(size: 40),
                    AdaptiveIconButton(
                      tooltip: l10n.Next_Song,
                      onPressed: () {
                        mediaPlayer.player.seekToNext();
                      },
                      icon: Icon(AdaptiveIcons.skip_next, size: 30),
                    ),
                    ValueListenableBuilder(
                      valueListenable: mediaPlayer.loopMode,
                      builder: (context, value, child) {
                        return AdaptiveIconButton(
                          tooltip: l10n.Change_Repeat_Mode,
                          onPressed: () {
                            mediaPlayer.changeLoopMode();
                          },
                          isSelected: value != LoopMode.off,
                          icon: Icon(
                            value == LoopMode.off || value == LoopMode.all
                                ? AdaptiveIcons.repeat_all
                                : AdaptiveIcons.repeat_one,
                            size: 30,
                            color: value == LoopMode.off
                                ? Colors.white.withValues(alpha: 0.3)
                                : null,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (song != null && songSourceOf(song!.extras).supportsDownload)
                  RepaintBoundary(
                    child: ListenableBuilder(
                      listenable: GetIt.I<DownloadManager>().songListenable(
                        song!.id,
                      ),
                      builder: (context, child) {
                        final Map? item = GetIt.I<DownloadManager>()
                            .getDownload(song!.id);
                        if (item != null) {
                          if (item['status'] == 'DOWNLOADING') {
                            final notifier =
                                GetIt.I<DownloadManager>().getProgressNotifier(
                                  song!.id,
                                ) ??
                                ValueNotifier(0.0);
                            return ValueListenableBuilder(
                              valueListenable: notifier,
                              builder: (context, double progress, child) {
                                return CircularProgressIndicator(
                                  value:
                                      item['status'] == 'DOWNLOADING' &&
                                          progress > 0.0
                                      ? progress
                                      : null,
                                  color: Colors.white,
                                  backgroundColor: Colors.black,
                                );
                              },
                            );
                          } else if (item['status'] == 'DOWNLOADED') {
                            return const Icon(Icons.download_done_outlined);
                          }
                        }
                        return AdaptiveIconButton(
                          tooltip: l10n.Download_Song,
                          onPressed: () {
                            GetIt.I<DownloadManager>().downloadSong(
                              song!.extras!,
                            );
                          },
                          icon: Icon(AdaptiveIcons.download, size: 30),
                        );
                      },
                    ),
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (song != null &&
                        songSourceOf(song!.extras).supportsVlc &&
                        VlcPlayerService.isSupported &&
                        VlcPlayerService.isInstalled)
                      Tooltip(
                        message: l10n.Play_In_VLC,
                        child: AdaptiveIconButton(
                          onPressed: () async {
                            BottomMessage.showText(
                              context,
                              l10n.Opening_In_VLC,
                            );
                            try {
                              await VlcPlayerService.playSong(
                                Map<String, dynamic>.from(song!.extras!),
                              );
                            } catch (_) {
                              if (context.mounted) {
                                BottomMessage.showText(
                                  context,
                                  l10n.Could_Not_Open_VLC,
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.play_circle_outline, size: 30),
                        ),
                      ),
                    if (songSourceOf(song?.extras).supportsPlayerOptions)
                      AdaptiveIconButton(
                        tooltip: l10n.More_Options,
                        onPressed: () {
                          Modals.showPlayerOptionsModal(
                            context,
                            mediaPlayer.currentSongNotifier.value!.extras!,
                          );
                        },
                        icon: Icon(AdaptiveIcons.more_vertical, size: 30),
                      ),
                  ],
                ),
              ],
            ),
            if (song != null && !isRow)
              SizedBox(height: 55 + MediaQuery.of(context).viewPadding.bottom),
          ],
        ),
      ),
    );
  }
}
