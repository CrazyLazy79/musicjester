import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/core/widgets/expressive_app_bar.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/core/widgets/expressive_list_group.dart';
import 'package:gyawun/core/widgets/expressive_list_tile.dart';
import 'package:gyawun/screens/settings/widgets/color_icon.dart';
import 'package:gyawun/services/bottom_message.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/services/library.dart';
import 'package:gyawun/services/library_health_service.dart';
import 'package:gyawun/services/local_music_service.dart';

String _healthTitle(BuildContext context, String title) {
  return title == 'Unknown title' ? S.of(context).Unknown_Title : title;
}

String _healthPlaylistTitle(BuildContext context, String title) {
  return title == 'Playlist' ? S.of(context).Playlist_Fallback : title;
}

String _healthReason(BuildContext context, String reason) {
  final s = S.of(context);
  return switch (reason) {
    'Download failed.' => s.Health_Reason_Download_Failed,
    'File is missing.' => s.Health_Reason_File_Missing,
    'Local file is missing.' => s.Health_Reason_Local_File_Missing,
    'Downloaded file is missing.' => s.Health_Reason_Downloaded_File_Missing,
    _ => reason,
  };
}

String _healthSource(BuildContext context, String source) {
  final s = S.of(context);
  return switch (source) {
    'Local files' => s.Local_Files,
    'Downloads' => s.Downloads,
    _ => source,
  };
}

/// Finds missing files, broken downloads, duplicate songs and playlists with
/// missing songs, and offers simple repair actions.
class LibraryHealthPage extends StatefulWidget {
  const LibraryHealthPage({super.key});

  @override
  State<LibraryHealthPage> createState() => _LibraryHealthPageState();
}

class _LibraryHealthPageState extends State<LibraryHealthPage> {
  LibraryHealthReport? _report;
  String? _error;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final report = await LibraryHealthService.fromApp().check();
      if (!mounted) return;
      setState(() {
        _report = report;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = S.of(context).Could_Not_Check_Library;
        _loading = false;
      });
    }
  }

  Future<void> _runAction(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        BottomMessage.showText(context, S.of(context).Could_Not_Finish_Repair);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String message, String doneText) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.of(context).Cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(doneText),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _rescanLocal() async {
    final local = GetIt.I<LocalMusicService>();
    final folder = local.folderPath;
    if (folder == null || folder.isEmpty) {
      BottomMessage.showText(context, S.of(context).Choose_Local_Folder_First);
      return;
    }
    await _runAction(() async {
      final count = await local.refreshFolder();
      if (!mounted) return;
      BottomMessage.showText(
        context,
        S.of(context).Local_Folder_Refreshed(count),
      );
      await _load();
    });
  }

  Future<void> _retryFailedDownloads() async {
    final failed =
        _report?.brokenDownloads
            .where((item) => item.isRetryable)
            .map((item) => Map<String, dynamic>.from(item.song))
            .toList() ??
        const [];
    if (failed.isEmpty) return;
    await _runAction(() async {
      await GetIt.I<DownloadManager>().restoreDownloads(songs: failed);
      if (!mounted) return;
      BottomMessage.showText(
        context,
        failed.length == 1
            ? S.of(context).Retrying_One_Failed_Download
            : S.of(context).Retrying_Failed_Downloads(failed.length),
      );
      await _load();
    });
  }

  Future<void> _removeCachedLocalSong(MissingLocalFile item) async {
    final ok = await _confirm(
      S.of(context).Remove_Missing_Local_Confirm,
      S.of(context).Remove,
    );
    if (!ok || !mounted) return;
    await _runAction(() async {
      await GetIt.I<LocalMusicService>().removeMissingSongs([item.path]);
      if (!mounted) return;
      BottomMessage.showText(context, S.of(context).Missing_Local_Removed);
      await _load();
    });
  }

  Future<void> _removeBrokenDownloads() async {
    final keys =
        _report?.brokenDownloads
            .map((item) => item.key)
            .where((key) => key.isNotEmpty)
            .toList() ??
        const [];
    if (keys.isEmpty) return;
    final ok = await _confirm(
      keys.length == 1
          ? S.of(context).Remove_Broken_Download_Confirm
          : S.of(context).Remove_Broken_Downloads_Confirm(keys.length),
      S.of(context).Remove,
    );
    if (!ok || !mounted) return;
    await _runAction(() async {
      await GetIt.I<DownloadManager>().deleteDownloads(keys);
      if (!mounted) return;
      BottomMessage.showText(
        context,
        keys.length == 1
            ? S.of(context).Removed_One_Broken_Download
            : S.of(context).Removed_Broken_Downloads(keys.length),
      );
      await _load();
    });
  }

  Future<void> _removeMissingFromPlaylist(PlaylistMissingSongs group) async {
    final playlistTitle = _healthPlaylistTitle(context, group.title);
    final ok = await _confirm(
      group.count == 1
          ? S.of(context).Remove_Missing_One_From_Playlist(playlistTitle)
          : S
                .of(context)
                .Remove_Missing_From_Playlist(group.count, playlistTitle),
      S.of(context).Remove,
    );
    if (!ok || !mounted) return;
    await _runAction(() async {
      final library = GetIt.I<LibraryService>();
      final raw = library.getPlaylist(group.playlistId);
      if (raw == null) {
        await _load();
        return;
      }
      final playlist = LibraryHealthService.playlistWithoutMissingSongs(
        raw,
        group.missing.map((item) => item.key),
      );
      await library.setPlaylists({group.playlistId: playlist});
      if (!mounted) return;
      BottomMessage.showText(
        context,
        S.of(context).Missing_Songs_Removed_From_Playlist,
      );
      await _load();
    });
  }

  Future<void> _removeDuplicateDownloads(DuplicateSongGroup group) async {
    final keys = group.downloadKeysToRemove;
    if (keys.isEmpty) return;
    final ok = await _confirm(
      keys.length == 1
          ? S.of(context).Remove_Duplicate_Download_Confirm
          : S.of(context).Remove_Duplicate_Downloads_Confirm(keys.length),
      S.of(context).Remove,
    );
    if (!ok || !mounted) return;
    await _runAction(() async {
      await GetIt.I<DownloadManager>().deleteDownloads(keys);
      if (!mounted) return;
      BottomMessage.showText(
        context,
        keys.length == 1
            ? S.of(context).Removed_One_Duplicate_Download
            : S.of(context).Removed_Duplicate_Downloads(keys.length),
      );
      await _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          ExpressiveAppBar(
            title: S.of(context).Library_Health,
            hasLeading: true,
            actions: [
              IconButton(
                key: const ValueKey('health-refresh'),
                tooltip: S.of(context).Check_Again,
                onPressed: _loading || _busy ? null : _load,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          ..._buildBody(context),
        ],
      ),
    );
  }

  List<Widget> _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    if (_loading) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_error != null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                  label: Text(S.of(context).Retry),
                ),
              ],
            ),
          ),
        ),
      ];
    }
    final report = _report!;
    if (report.isHealthy) {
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
                    Icons.health_and_safety_rounded,
                    size: 64,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    S.of(context).Library_Healthy_Title,
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    S.of(context).Library_Healthy_Desc,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    final sections = <Widget>[];
    if (report.missingLocalFiles.isNotEmpty) {
      sections.add(
        _section(
          context,
          title: S
              .of(context)
              .Missing_Local_Files_Section(report.missingLocalFiles.length),
          children: [
            ExpressiveListTile(
              key: const ValueKey('health-rescan-local'),
              title: Text(S.of(context).Rescan_Local_Folder),
              subtitle: Text(S.of(context).Update_Local_Song_List),
              leading: const ColorIcon(
                icon: Icons.folder_open,
                boxColor: Color(0xFFE8DEF8),
                iconColor: Color(0xFF1D192B),
              ),
              trailing: const Icon(Icons.refresh),
              onTap: _busy ? null : _rescanLocal,
            ),
            for (final item in report.missingLocalFiles)
              ExpressiveListTile(
                key: ValueKey('health-missing-local-${item.path}'),
                title: Text(_healthTitle(context, item.title)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.path.isEmpty
                          ? S.of(context).No_File_Path
                          : item.path,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.isCached)
                      TextButton(
                        key: ValueKey(
                          'health-remove-missing-local-${item.path}',
                        ),
                        onPressed: _busy
                            ? null
                            : () => _removeCachedLocalSong(item),
                        child: Text(
                          S.of(context).Remove_Missing,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
                leading: const Icon(Icons.music_off_outlined),
              ),
          ],
        ),
      );
    }

    if (report.brokenDownloads.isNotEmpty) {
      final failedCount = report.brokenDownloads
          .where((item) => item.isRetryable)
          .length;
      sections.add(
        _section(
          context,
          title: S
              .of(context)
              .Broken_Downloads_Section(report.brokenDownloads.length),
          children: [
            if (failedCount > 0)
              ExpressiveListTile(
                key: const ValueKey('health-retry-failed'),
                title: Text(
                  failedCount == 1
                      ? S.of(context).Retry_One_Failed_Download
                      : S.of(context).Retry_Failed_Downloads(failedCount),
                ),
                leading: const ColorIcon(
                  icon: Icons.refresh,
                  boxColor: Color(0xFFD7E3FF),
                  iconColor: Color(0xFF001B3D),
                ),
                trailing: const Icon(Icons.replay),
                onTap: _busy ? null : _retryFailedDownloads,
              ),
            ExpressiveListTile(
              key: const ValueKey('health-remove-broken'),
              title: Text(S.of(context).Remove_Broken_Downloads),
              subtitle: Text(S.of(context).Delete_Broken_Entries_Subtitle),
              leading: const ColorIcon(
                icon: Icons.delete_outline,
                boxColor: Color(0xFFFFDAD6),
                iconColor: Color(0xFF410002),
              ),
              trailing: const Icon(Icons.delete_outline),
              onTap: _busy ? null : _removeBrokenDownloads,
            ),
            for (final item in report.brokenDownloads)
              ExpressiveListTile(
                title: Text(_healthTitle(context, item.title)),
                subtitle: Text(_healthReason(context, item.reason)),
                leading: const Icon(Icons.downloading_outlined),
              ),
          ],
        ),
      );
    }

    if (report.playlistsWithMissingSongs.isNotEmpty) {
      sections.add(
        _section(
          context,
          title: S
              .of(context)
              .Playlists_Missing_Songs_Section(
                report.playlistsWithMissingSongs.length,
              ),
          children: [
            for (final group in report.playlistsWithMissingSongs)
              ExpressiveListTile(
                key: ValueKey('health-playlist-${group.playlistId}'),
                title: Text(_healthPlaylistTitle(context, group.title)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.missing
                          .map(
                            (item) =>
                                '${_healthTitle(context, item.title)} '
                                '(${_healthReason(context, item.reason)})',
                          )
                          .join(', '),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    TextButton(
                      key: ValueKey(
                        'health-remove-playlist-${group.playlistId}',
                      ),
                      onPressed: _busy
                          ? null
                          : () => _removeMissingFromPlaylist(group),
                      child: Text(
                        S.of(context).Remove_Missing,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                leading: const Icon(Icons.playlist_remove),
              ),
          ],
        ),
      );
    }

    if (report.duplicateGroups.isNotEmpty) {
      sections.add(
        _section(
          context,
          title: S
              .of(context)
              .Duplicate_Songs_Section(report.duplicateGroups.length),
          children: [
            for (final group in report.duplicateGroups)
              ExpressiveListTile(
                key: ValueKey('health-duplicate-${group.key}'),
                title: Text(
                  group.artist.isEmpty
                      ? _healthTitle(context, group.title)
                      : '${_healthTitle(context, group.title)} • ${group.artist}',
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.entries
                          .map(
                            (entry) => entry.path.isEmpty
                                ? _healthSource(context, entry.source)
                                : '${_healthSource(context, entry.source)}: ${entry.path}',
                          )
                          .join('\n'),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (group.downloadKeysToRemove.isNotEmpty)
                      TextButton(
                        key: ValueKey('health-remove-duplicate-${group.key}'),
                        onPressed: _busy
                            ? null
                            : () => _removeDuplicateDownloads(group),
                        child: Text(
                          S.of(context).Remove_Copy,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
                leading: const Icon(Icons.content_copy),
              ),
          ],
        ),
      );
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        sliver: SliverToBoxAdapter(
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      report.totalIssues == 1
                          ? S.of(context).Issues_Found_One
                          : S.of(context).Issues_Found(report.totalIssues),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  for (var i = 0; i < sections.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    sections[i],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ];
  }

  Widget _section(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    return ExpressiveListGroup(title: title, children: children);
  }
}
