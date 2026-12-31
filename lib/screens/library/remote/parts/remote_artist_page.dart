part of '../remote_music_page.dart';

class RemoteArtistPage extends StatefulWidget {
  const RemoteArtistPage({super.key, required this.artist});

  final RemoteArtist artist;

  @override
  State<RemoteArtistPage> createState() => _RemoteArtistPageState();
}

class _RemoteArtistPageState extends State<RemoteArtistPage> {
  RemoteMusicService get _service => GetIt.I<RemoteMusicService>();

  List<RemoteAlbum> _albums = const [];
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _loadAlbums();
  }

  Future<void> _loadAlbums() async {
    final request = ++_requestId;
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final albums = await _service.fetchArtistAlbums(widget.artist.id);
      if (!mounted || request != _requestId) return;
      setState(() {
        _albums = albums;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _requestId) return;
      setState(() {
        _loading = false;
        _error = e is RemoteMusicException
            ? e.message
            : 'Could not load albums. Check your connection.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final artist = widget.artist;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          ExpressiveAppBar(title: artist.name, hasLeading: true),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: RemoteCover(
                      coverUrl: artist.imageUrl,
                      width: 88,
                      height: 88,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Artist', style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          _albums.isEmpty
                              ? (artist.albumCount == 1
                                    ? '1 album'
                                    : '${artist.albumCount} albums')
                              : (_albums.length == 1
                                    ? '1 album'
                                    : '${_albums.length} albums'),
                          style: theme.textTheme.bodySmall,
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _error!,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: AdaptiveProgressRing()),
            )
          else if (_error != null && _albums.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: FilledButton(
                  onPressed: _loadAlbums,
                  child: const Text('Retry'),
                ),
              ),
            )
          else if (_albums.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: Text('No albums for this artist.')),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              sliver: SliverList.builder(
                itemCount: _albums.length,
                itemBuilder: (context, index) {
                  final album = _albums[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: LibraryTile(
                      isFirst: index == 0,
                      isLast: index == _albums.length - 1,
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: RemoteCover(
                          coverUrl: album.coverUrl,
                          width: 46,
                          height: 46,
                        ),
                      ),
                      title: Text(
                        album.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        [
                          if (album.year != null) '${album.year}',
                          if (album.songCount > 0)
                            album.songCount == 1
                                ? '1 song'
                                : '${album.songCount} songs',
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Icon(FluentIcons.chevron_right_24_filled),
                      onTap: () =>
                          context.push('/library/remote/album', extra: album),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
