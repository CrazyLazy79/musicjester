import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/core/widgets/library_tile.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/utils/bottom_modals.dart';

import '../../utils/song_thumbnail.dart';

class SongTile extends StatelessWidget {
  const SongTile({
    required this.song,
    this.playlistId,
    this.onTap,
    this.onLongPress,
    this.icon,
    this.onIconPress,
    this.isFirst = true,
    this.isLast = true,
    super.key,
  });
  final Map song;
  final String? playlistId;
  final Function? onTap;
  final Function? onLongPress;
  final IconData? icon;
  final Function? onIconPress;
  final bool isFirst;
  final bool isLast;

  void _onTap(BuildContext context, Map song) async {
    if (song['endpoint'] != null && song['videoId'] == null) {
      context.push('/browse', extra: {'endpoint': song['endpoint']});
    } else {
      await GetIt.I<MediaPlayer>().playSong(Map.from(song));
    }
  }

  void _onLongPress(BuildContext context, Map song) {
    if (song['videoId'] != null) {
      Modals.showSongBottomModal(context, song);
    }
  }

  void _onIconPress(BuildContext context, Map song) {
    if (song['videoId'] != null) {
      Modals.showSongBottomModal(context, song);
    }
  }

  @override
  Widget build(BuildContext context) {
    double height = 50;
    final aspectRatio = song['aspectRatio'];
    if (aspectRatio is num && aspectRatio.isFinite && aspectRatio > 0) {
      height = (50 / aspectRatio).toDouble();
    }
    return LibraryTile(
      onTap: () => (onTap ?? _onTap)(context, song),
      onLongPress: () => (onLongPress ?? _onLongPress)(context, song),
      title: Text(
        song['title'] ?? "",
        maxLines: 1,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SongThumbnail(
          song: song,
          height: height,
          width: 50,
          fit: BoxFit.cover,
        ),
      ),
      subtitle: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (song['explicit'] == true)
            Padding(
              padding: const EdgeInsets.only(right: 2),
              child: Icon(
                Icons.explicit,
                size: 18,
                color: Colors.grey.withValues(alpha: 0.9),
              ),
            ),
          Expanded(
            child: Text(
              song['subtitle'] ??
                  song['artists']?.map((e) => e['name'])?.join(',') ??
                  '',
              maxLines: 1,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      trailing: song['videoId'] == null
          ? null
          : IconButton(
              onPressed: () => (onIconPress ?? _onIconPress)(context, song),
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              iconSize: 20,
              icon: Icon(icon ?? FluentIcons.more_vertical_24_filled),
            ),
      isFirst: isFirst,
      isLast: isLast,
    );
  }
}
