import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/core/widgets/expressive_app_bar.dart';
import 'package:gyawun/core/widgets/library_tile.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/services/local_music_service.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/utils/adaptive_widgets/adaptive_widgets.dart';
import 'package:gyawun/utils/desktop_file_picker.dart';
import 'package:gyawun/utils/song_thumbnail.dart';
import 'package:just_audio_background/just_audio_background.dart';

class LocalMusicPage extends StatefulWidget {
  const LocalMusicPage({super.key});

  @override
  State<LocalMusicPage> createState() => _LocalMusicPageState();
}

class _LocalMusicPageState extends State<LocalMusicPage> {
  LocalMusicService get _service => GetIt.I<LocalMusicService>();
  MediaPlayer get _player => GetIt.I<MediaPlayer>();
  bool _picking = false;
  String? _error;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  Future<void> _chooseFolder() async {
    if (_picking) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final settings = GetIt.I<SettingsManager>();
      final path = await pickDirectory(
        context,
        initialDirectory: _service.folderPath ?? settings.appFolder,
        recentDirectories: settings.recentFolders,
      );
      if (path == null || !mounted) return;
      await _scanFolder(path);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _scanFolder(String path) async {
    if (!mounted) return;
    setState(() => _error = null);
    try {
      final count = await _service.scanFolder(path);
      if (!mounted) return;
      if (_service.folderPath == path &&
          GetIt.I.isRegistered<SettingsManager>()) {
        await GetIt.I<SettingsManager>().addRecentFolder(path);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context).Songs_Found(count)),
          duration: const Duration(seconds: 3),
        ),
      );
    } on LocalMusicException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = S.of(context).Could_Not_Scan_Folder);
    }
  }

  Future<void> _clearFolder() async {
    await _service.clearFolder();
    if (!mounted) return;
    setState(() => _error = null);
  }

  void _onSongPressed(Map<String, dynamic> song, bool isCurrent) {
    if (isCurrent) {
      final player = _player.player;
      if (player.playing) {
        player.pause();
      } else {
        player.play();
      }
      return;
    }
    unawaited(_player.playSong(Map<String, dynamic>.from(song)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _service,
      builder: (context, child) => Scaffold(
        body: CustomScrollView(
          slivers: [
            ExpressiveAppBar(
              title: S.of(context).Local_Files,
              hasLeading: true,
              actions: [
                IconButton(
                  tooltip: S.of(context).Choose_Folder,
                  onPressed: (_picking || _service.isScanning)
                      ? null
                      : _chooseFolder,
                  icon: const Icon(Icons.folder_open),
                ),
                if (_service.folderPath != null) ...[
                  IconButton(
                    tooltip: S.of(context).Rescan_Local_Folder,
                    onPressed: _service.isScanning
                        ? null
                        : () => _scanFolder(_service.folderPath!),
                    icon: const Icon(Icons.refresh),
                  ),
                  IconButton(
                    tooltip: S.of(context).Clear_Folder,
                    onPressed: _service.isScanning ? null : _clearFolder,
                    icon: const Icon(Icons.folder_delete_outlined),
                  ),
                ],
              ],
            ),
            ..._buildBody(context),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    if (_service.isScanning) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AdaptiveProgressRing(),
                const SizedBox(height: 16),
                Text(S.of(context).In_Progress),
              ],
            ),
          ),
        ),
      ];
    }
    final folder = _service.folderPath;
    if (folder == null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.library_music_outlined,
                    size: 64,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    S.of(context).Choose_Local_Folder_First,
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: (_picking || _service.isScanning)
                        ? null
                        : _chooseFolder,
                    icon: const Icon(Icons.folder_open),
                    label: Text(S.of(context).Choose_Folder),
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    final allSongs = _service.songs;
    final songs = LocalMusicService.filterSongs(allSongs, _query);
    final searching = _query.trim().isNotEmpty;
    final String countLabel;
    if (searching) {
      countLabel = S.of(context).Matches_Count(songs.length);
    } else {
      countLabel = S.of(context).Songs_Count(allSongs.length);
    }
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                folder,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 2),
              Text(countLabel, style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              TextField(
                controller: _searchController,
                autocorrect: false,
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: S.of(context).Search_Songs,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: S.of(context).Clear_Search,
                          icon: const Icon(Icons.close),
                          onPressed: _clearSearch,
                        ),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ],
            ],
          ),
        ),
      ),
      if (allSongs.isEmpty)
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: Text(S.of(context).No_Audio_Files_Found)),
        )
      else if (songs.isEmpty)
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Text(S.of(context).No_Songs_Match(_query.trim())),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          sliver: SliverList.builder(
            itemCount: songs.length,
            itemBuilder: (context, index) => _LocalSongTile(
              song: songs[index],
              player: _player,
              isFirst: index == 0,
              isLast: index == songs.length - 1,
              onPressed: _onSongPressed,
            ),
          ),
        ),
    ];
  }
}

class _LocalSongTile extends StatelessWidget {
  const _LocalSongTile({
    required this.song,
    required this.player,
    required this.isFirst,
    required this.isLast,
    required this.onPressed,
  });

  final Map<String, dynamic> song;
  final MediaPlayer player;
  final bool isFirst;
  final bool isLast;
  final void Function(Map<String, dynamic> song, bool isCurrent) onPressed;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MediaItem?>(
      valueListenable: player.currentSongNotifier,
      builder: (context, currentSong, child) {
        final isCurrent = currentSong?.id == song['videoId'];
        return ValueListenableBuilder<ButtonState>(
          valueListenable: player.buttonState,
          builder: (context, buttonState, child) {
            final playing = isCurrent && buttonState == ButtonState.playing;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: LibraryTile(
                isFirst: isFirst,
                isLast: isLast,
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SongThumbnail(
                    song: song,
                    height: 46,
                    width: 46,
                    fit: BoxFit.cover,
                  ),
                ),
                title: Text(
                  song['title']?.toString() ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  song['subtitle']?.toString() ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => onPressed(song, isCurrent),
                trailing: IconButton(
                  tooltip: playing ? S.of(context).Pause : S.of(context).Play,
                  icon: Icon(
                    playing ? Icons.pause : Icons.play_arrow,
                    size: 28,
                  ),
                  onPressed: () => onPressed(song, isCurrent),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
