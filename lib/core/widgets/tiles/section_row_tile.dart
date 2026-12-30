import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/utils/bottom_modals.dart';

class SectionRowTile extends StatelessWidget {
  const SectionRowTile({super.key, required this.item});

  final Map item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    const imageHeight = 160.0;
    final isHorizontal =
        item['aspectRatio'] != null && item['aspectRatio'] != 1;
    final imageWidth = isHorizontal ? imageHeight * (16 / 9) : imageHeight;
    final thumbnails = item['thumbnails'] as List? ?? const [];
    final thumbnail = thumbnails.length > 2
        ? thumbnails[1]['url']
        : thumbnails.isNotEmpty
        ? thumbnails[0]['url']
        : null;
    final isArtist = item['type'] == 'ARTIST';
    return SizedBox(
      width: imageWidth + 16,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          enableFeedback: true,
          hoverColor: theme.colorScheme.onSurface.withValues(alpha: 0.08),
          onTap: () async {
            if (item['endpoint'] != null && item['videoId'] == null) {
              context.push('/browse', extra: {'endpoint': item['endpoint']});
            } else {
              await GetIt.I<MediaPlayer>().playSong(Map.from(item));
            }
          },
          onLongPress: () {
            if (item['videoId'] != null) {
              Modals.showSongBottomModal(context, item);
            } else if (item['playlistId'] != null) {
              Modals.showPlaylistBottomModal(context, item);
            }
          },
          onSecondaryTap: () {
            if (item['videoId'] != null) {
              Modals.showSongBottomModal(context, item);
            } else if (item['playlistId'] != null) {
              Modals.showPlaylistBottomModal(context, item);
            }
          },
          child: RepaintBoundary(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(isArtist ? 80 : 4),
                    child: SizedBox(
                      height: imageHeight,
                      width: imageWidth,
                      child: thumbnail == null
                          ? ColoredBox(
                              color: theme.colorScheme.surfaceContainerHigh,
                              child: Icon(
                                isArtist ? Icons.person : Icons.music_note,
                                size: 48,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            )
                          : Image(
                              image: CachedNetworkImageProvider(
                                thumbnail,
                                maxHeight: (imageHeight * pixelRatio).round(),
                                maxWidth: (imageWidth * pixelRatio).round(),
                              ),
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  ColoredBox(
                                    color:
                                        theme.colorScheme.surfaceContainerHigh,
                                    child: Icon(
                                      isArtist ? Icons.person : Icons.music_note,
                                      size: 48,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item['title'] ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  if (item['subtitle'] != null &&
                      item['subtitle']!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        item['subtitle']!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
