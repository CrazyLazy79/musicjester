import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/utils/bottom_modals.dart';

class SectionListTile extends StatelessWidget {
  const SectionListTile({
    super.key,
    required this.item,
    this.onTap,
    this.items,
    this.isFirst = false,
    this.isLast = false,
  });
  final Map item;
  final List<Map>? items;
  final void Function()? onTap;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final thumbnails = item['thumbnails'] as List? ?? const [];
    final thumbnail = thumbnails.isNotEmpty ? thumbnails[0] : null;

    return Material(
      color: Colors.transparent,
      child: ListTile(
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
          }
        },
        enableFeedback: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        hoverColor: theme.colorScheme.onSurface.withValues(alpha: 0.08),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading: thumbnail?['url'] == null
            ? null
            : SizedBox(
                width: 48,
                height: 48,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    item['type'] == 'ARTIST' ? 24 : 4,
                  ),
                  child: Image(
                    image: CachedNetworkImageProvider(
                      thumbnail!['url'],
                      maxHeight: (48 * pixelRatio).round(),
                      maxWidth: (48 * pixelRatio).round(),
                    ),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => ColoredBox(
                      color: theme.colorScheme.surfaceContainerHigh,
                      child: Icon(
                        item['type'] == 'ARTIST'
                            ? Icons.person
                            : Icons.music_note,
                        size: 22,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
        title: Text(
          item['title'] ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          item['subtitle'] ??
              item['artists']?.map((e) => e['name'])?.join(', ') ??
              '',
          maxLines: 1,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 12,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        trailing: item['videoId'] != null
            ? IconButton(
                onPressed: () {
                  Modals.showSongBottomModal(context, item);
                },
                color: theme.colorScheme.onSurfaceVariant,
                iconSize: 20,
                icon: const Icon(Icons.more_vert_rounded),
              )
            : Icon(
                FluentIcons.chevron_right_24_filled,
                color: theme.colorScheme.onSurfaceVariant,
              ),
      ),
    );
  }
}
