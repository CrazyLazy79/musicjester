import 'package:cached_network_image/cached_network_image.dart';
import 'package:expandable_text/expandable_text.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/services/download_manager.dart';
import 'package:gyawun/utils/adaptive_widgets/listtile.dart';
import 'package:gyawun/utils/extensions.dart';

class DownloadingSongTile extends StatelessWidget {
  const DownloadingSongTile({required this.song, super.key});
  final Map song;
  @override
  Widget build(BuildContext context) {
    final rawThumbnails = song['thumbnails'];
    final thumbnails = rawThumbnails is List
        ? rawThumbnails.whereType<Map>().toList(growable: false)
        : const <Map>[];
    final wideThumbnails = thumbnails
        .where((thumbnail) {
          final width = thumbnail['width'];
          return width is num && width >= 50;
        })
        .toList(growable: false);
    final preferredThumbnails = wideThumbnails.isNotEmpty
        ? wideThumbnails
        : thumbnails;
    final thumbnailUrl = preferredThumbnails.isEmpty
        ? null
        : preferredThumbnails.first['url'];
    final imageUrl = thumbnailUrl is String && thumbnailUrl.isNotEmpty
        ? thumbnailUrl
        : null;
    final aspectRatio = song['aspectRatio'];
    double height =
        aspectRatio is num && aspectRatio.isFinite && aspectRatio > 0
        ? (50 / aspectRatio).toDouble()
        : 50.0;
    if (!height.isFinite || height <= 0) height = 50;
    final notifier = GetIt.I<DownloadManager>().getProgressNotifier(
      song['videoId'],
    );
    return AdaptiveListTile(
      title: Text(song['title'] ?? "", maxLines: 1),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: imageUrl != null
            ? CachedNetworkImage(
                imageUrl: imageUrl,
                height: height,
                width: 50,
                fit: BoxFit.cover,
                errorWidget: (context, url, error) => SizedBox(
                  height: height,
                  width: 50,
                  child: const Icon(Icons.music_note),
                ),
              )
            : SizedBox(
                height: height,
                width: 50,
                child: const Icon(Icons.music_note),
              ),
      ),
      subtitle: (notifier != null)
          ? ValueListenableBuilder(
              valueListenable: notifier,
              builder: (context, progress, child) => LinearProgressIndicator(
                value: progress,
                color: Theme.of(context).primaryColor,
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.3),
              ),
            )
          : LinearProgressIndicator(
              value: 0.0,
              color: Theme.of(context).primaryColor,
              backgroundColor: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.3),
            ),
      trailing: song['status'] == 'DOWNLOADING'
          ? IconButton(
              tooltip: S.of(context).Pause_Download,
              onPressed: () async {
                await GetIt.I<DownloadManager>().pauseDownload(song['videoId']);
              },
              icon: const Icon(Icons.pause),
            )
          : song['status'] == 'PAUSED'
          ? IconButton(
              tooltip: S.of(context).Resume_Download,
              onPressed: () async {
                await GetIt.I<DownloadManager>().resumeDownload(song);
              },
              icon: const Icon(Icons.play_arrow),
            )
          : null,
      description: song['type'] == 'EPISODE' && song['description'] != null
          ? ExpandableText(
              song['description'].split('\n')?[0] ?? '',
              expandText: S.of(context).Show_More,
              collapseText: S.of(context).Show_Less,
              maxLines: 3,
              style: TextStyle(color: context.subtitleColor),
            )
          : null,
    );
  }
}
