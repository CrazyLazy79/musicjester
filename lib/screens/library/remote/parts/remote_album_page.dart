part of '../remote_music_page.dart';

class RemoteAlbumPage extends StatefulWidget {
  const RemoteAlbumPage({super.key, required this.album});

  final RemoteAlbum album;

  @override
  State<RemoteAlbumPage> createState() => _RemoteAlbumPageState();
}

class _RemoteAlbumPageState extends State<RemoteAlbumPage> {
  RemoteMusicService get _service => GetIt.I<RemoteMusicService>();
  MediaPlayer get _player => GetIt.I<MediaPlayer>();

  List<RemoteTrack> _tracks = const [];
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _loadTracks();
  }

  Future<void> _loadTracks() async {
    final request = ++_requestId;
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tracks = await _service.fetchAlbumTracks(widget.album.id);
      if (!mounted || request != _requestId) return;
      setState(() {
        _tracks = tracks;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _requestId) return;
      setState(() {
        _loading = false;
        _error = e is RemoteMusicException
            ? e.message
            : 'Could not load tracks. Check your connection.';
      });
    }
  }

  void _playAll({bool shuffle = false}) {
    final songs = [for (final track in _tracks) _service.trackToSong(track)];
    if (songs.isEmpty) return;
    if (shuffle) songs.shuffle();
    unawaited(
      _player.playAll(songs, queueId: 'remote-album:${widget.album.id}'),
    );
  }

  void _onTrackPressed(int index, Map<String, dynamic> song, bool isCurrent) {
    if (isCurrent) {
      final player = _player.player;
      if (player.playing) {
        player.pause();
      } else {
        player.play();
      }
      return;
    }
    final songs = [for (final track in _tracks) _service.trackToSong(track)];
    unawaited(_player.playAll(songs, index: index));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final album = widget.album;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          ExpressiveAppBar(title: album.name, hasLeading: true),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: RemoteCover(
                      coverUrl: album.coverUrl,
                      width: 88,
                      height: 88,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          album.artist.isEmpty
                              ? 'Unknown artist'
                              : album.artist,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (album.year != null) '${album.year}',
                            if (_tracks.isNotEmpty)
                              _tracks.length == 1
                                  ? '1 song'
                                  : '${_tracks.length} songs',
                          ].join(' • '),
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
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonalIcon(
                  onPressed: _tracks.isEmpty
                      ? null
                      : () => _playAll(shuffle: true),
                  icon: const Icon(FluentIcons.arrow_shuffle_24_filled),
                  label: Text(S.of(context).Shuffle),
                ),
              ),
            ),
          ),
          if (_loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: AdaptiveProgressRing()),
            )
          else if (_error != null && _tracks.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton(
                      onPressed: _loadTracks,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else if (_tracks.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: Text('No tracks in this album.')),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              sliver: SliverList.builder(
                itemCount: _tracks.length,
                itemBuilder: (context, index) {
                  final track = _tracks[index];
                  final song = _service.trackToSong(track);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: _RemoteTrackTile(
                      song: song,
                      player: _player,
                      isFirst: index == 0,
                      isLast: index == _tracks.length - 1,
                      onPressed: () => _onTrackPressed(index, song, false),
                      onToggle: () => _onTrackPressed(index, song, true),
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
