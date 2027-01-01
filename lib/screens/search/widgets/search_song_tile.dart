part of '../search_page.dart';

class _UnifiedSongTile extends StatelessWidget {
  const _UnifiedSongTile({required this.item, required this.source});

  final Map<String, dynamic> item;
  final SearchSource source;

  bool get _showStreamingMenu =>
      source == SearchSource.streaming && item['videoId'] != null;

  bool get _isDownloaded {
    if (source != SearchSource.streaming) return false;
    final id = item['videoId']?.toString();
    if (id == null || id.isEmpty) return false;
    final download = GetIt.I<DownloadManager>().getDownload(id);
    return download?['status'] == 'DOWNLOADED';
  }

  void _openStreamingMenu(BuildContext context) {
    if (_showStreamingMenu) Modals.showSongBottomModal(context, item);
  }

  String _subtitleText() {
    final subtitle = item['subtitle'];
    if (subtitle != null && subtitle.toString().isNotEmpty) {
      return subtitle.toString();
    }
    final artists = item['artists'];
    if (artists is List) {
      return artists
          .map((artist) => artist is Map ? artist['name'] : artist)
          .where((name) => name != null)
          .join(', ');
    }
    return '';
  }

  Widget? _downloadButton(BuildContext context, String id) {
    if (id.isEmpty) return null;
    final manager = GetIt.I<DownloadManager>();
    final download = manager.getDownload(id);
    final status = download?['status']?.toString();
    if (status == 'DOWNLOADED') return null;
    final s = S.of(context);
    if (status == 'DOWNLOADING' || status == 'QUEUED') {
      return Tooltip(
        message: s.Downloading,
        child: const Padding(
          padding: EdgeInsets.all(12),
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    final paused = status == 'PAUSED';
    final failed = status == 'FAILED' || status == 'DELETED';
    final duplicate = manager.findDuplicate(Map<String, dynamic>.from(item));
    if (duplicate != null &&
        duplicate.kind != DownloadDuplicateKind.downloading) {
      return IconButton(
        key: ValueKey('search-download-$id'),
        tooltip: DownloadActions.duplicateMessage(context, duplicate),
        color: Theme.of(context).colorScheme.primary,
        iconSize: 20,
        onPressed: () => DownloadActions.startSong(context, item),
        icon: const Icon(Icons.download_done_rounded),
      );
    }
    return IconButton(
      key: ValueKey('search-download-$id'),
      tooltip: paused
          ? s.Resume_Download
          : failed
          ? s.Download_Failed_Try_Again
          : s.Download,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      iconSize: 20,
      onPressed: () {
        if (paused) {
          unawaited(
            manager.resumeDownload(Map<String, dynamic>.from(download ?? item)),
          );
        } else {
          DownloadActions.startSong(context, item);
        }
      },
      icon: Icon(
        paused
            ? Icons.play_arrow_rounded
            : failed
            ? Icons.refresh_rounded
            : Icons.download_rounded,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = S.of(context);
    final subtitle = _subtitleText();
    final id = item['videoId']?.toString() ?? '';
    final downloaded = _isDownloaded;
    return LibraryTile(
      onTap: () async {
        await GetIt.I<MediaPlayer>().playSong(Map<String, dynamic>.from(item));
      },
      onLongPress: _showStreamingMenu
          ? () => _openStreamingMenu(context)
          : null,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SongThumbnail(
          key: ValueKey('${id}_${downloaded ? 'local' : 'remote'}'),
          song: item,
          height: 48,
          width: 48,
          fit: BoxFit.cover,
        ),
      ),
      title: Text(
        item['title']?.toString() ?? '',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
      ),
      subtitle: subtitle.isEmpty
          ? null
          : Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
      trailing: _showStreamingMenu
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isDownloaded)
                  Semantics(
                    label: s.Downloaded,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.download_done_rounded,
                            size: 14,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            s.Downloaded,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  _downloadButton(context, id) ?? const SizedBox.shrink(),
                IconButton(
                  tooltip: s.More_Options,
                  onPressed: () => _openStreamingMenu(context),
                  color: theme.colorScheme.onSurfaceVariant,
                  iconSize: 20,
                  icon: const Icon(FluentIcons.more_vertical_24_filled),
                ),
              ],
            )
          : null,
    );
  }
}
