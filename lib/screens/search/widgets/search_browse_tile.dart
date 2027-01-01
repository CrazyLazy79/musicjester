part of '../search_page.dart';

class _UnifiedBrowseTile extends StatelessWidget {
  const _UnifiedBrowseTile({required this.item});

  final Map<String, dynamic> item;

  bool get _isArtist {
    final type = item['type']?.toString().toUpperCase();
    return type == 'ARTIST' || type == 'PROFILE';
  }

  Widget _fallbackThumbnail(ThemeData theme) {
    return Container(
      width: 48,
      height: 48,
      color: theme.colorScheme.surfaceContainerHigh,
      child: Icon(
        _isArtist ? Icons.person_rounded : Icons.album_rounded,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }

  Widget _thumbnail(ThemeData theme) {
    final thumbnails = item['thumbnails'];
    String url = '';
    if (thumbnails is List && thumbnails.isNotEmpty) {
      final first = thumbnails.first;
      if (first is Map) url = first['url']?.toString() ?? '';
    }
    final fallback = _fallbackThumbnail(theme);
    final image = url.trim().isEmpty
        ? fallback
        : Image.network(
            url,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback,
          );
    return _isArtist
        ? ClipOval(child: image)
        : ClipRRect(borderRadius: BorderRadius.circular(4), child: image);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final endpoint = item['endpoint'];
    final browseId = endpoint is Map
        ? endpoint['browseId']?.toString() ?? ''
        : '';
    final subtitle = item['subtitle']?.toString() ?? '';
    final kind = _isArtist ? 'artist' : 'album';
    return LibraryTile(
      key: ValueKey(
        'search-browse-$kind-${browseId.isNotEmpty ? browseId : item['title']}',
      ),
      onTap: endpoint is Map
          ? () {
              context.push(
                '/browse',
                extra: {'endpoint': Map<String, dynamic>.from(endpoint)},
              );
            }
          : null,
      leading: _thumbnail(theme),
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
      trailing: endpoint is Map
          ? Icon(
              Icons.chevron_right_rounded,
              color: theme.colorScheme.onSurfaceVariant,
            )
          : null,
    );
  }
}
