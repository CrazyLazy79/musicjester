part of '../remote_music_page.dart';

class _RemoteTrackTile extends StatelessWidget {
  const _RemoteTrackTile({
    required this.song,
    required this.player,
    required this.isFirst,
    required this.isLast,
    required this.onPressed,
    required this.onToggle,
  });

  final Map<String, dynamic> song;
  final MediaPlayer player;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onPressed;
  final VoidCallback onToggle;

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
            void toggle() {
              if (isCurrent) {
                onToggle();
              } else {
                onPressed();
              }
            }

            return LibraryTile(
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
                song['artist']?.toString() ??
                    song['albumName']?.toString() ??
                    '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: toggle,
              trailing: IconButton(
                tooltip: playing ? 'Pause' : 'Play',
                icon: Icon(playing ? Icons.pause : Icons.play_arrow, size: 28),
                onPressed: toggle,
              ),
            );
          },
        );
      },
    );
  }
}

class RemoteCover extends StatelessWidget {
  const RemoteCover({
    super.key,
    required this.coverUrl,
    required this.width,
    required this.height,
  });

  final String? coverUrl;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: SizedBox(
        width: width,
        height: height,
        child: Icon(
          Icons.album,
          size: width * 0.55,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
    final url = coverUrl ?? '';
    if (url.isEmpty) return placeholder;
    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: BoxFit.cover,
      placeholder: (context, url) => placeholder,
      errorWidget: (context, url, error) => placeholder,
    );
  }
}
