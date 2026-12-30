import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:gyawun/core/widgets/expressive_app_bar.dart';
import 'package:gyawun/core/widgets/library_tile.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/remote_music_service.dart';
import 'package:gyawun/utils/adaptive_widgets/adaptive_widgets.dart';
import 'package:gyawun/utils/song_thumbnail.dart';
import 'package:just_audio_background/just_audio_background.dart';

class RemoteMusicPage extends StatefulWidget {
  const RemoteMusicPage({super.key});

  @override
  State<RemoteMusicPage> createState() => _RemoteMusicPageState();
}

class _RemoteMusicPageState extends State<RemoteMusicPage> {
  RemoteMusicService get _service => GetIt.I<RemoteMusicService>();

  final _urlController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _searchController = TextEditingController();

  static const int _albumPageSize = 50;

  List<RemoteAlbum> _albums = const [];
  bool _hasMoreAlbums = false;
  bool _loadingMoreAlbums = false;
  List<RemoteAlbum> _searchResults = const [];
  String _searchQuery = '';
  bool _searching = false;
  String? _searchError;
  Timer? _searchDebounce;
  int _searchRequestId = 0;
  bool _loadingAlbums = false;
  bool _connecting = false;
  String? _error;
  int _requestId = 0;

  // 0 = albums, 1 = artists, 2 = playlists
  int _tab = 0;
  List<RemoteArtist> _artists = const [];
  bool _artistsLoaded = false;
  bool _loadingArtists = false;
  String? _artistsError;
  int _artistsRequestId = 0;
  List<RemotePlaylist> _playlists = const [];
  bool _playlistsLoaded = false;
  bool _loadingPlaylists = false;
  String? _playlistsError;
  int _playlistsRequestId = 0;

  @override
  void initState() {
    super.initState();
    _urlController.text = _service.serverUrl ?? '';
    _usernameController.text = _service.username ?? '';
    if (_service.isLoggedIn) _loadAlbums();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _urlController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchRequestId++;
    _searchController.clear();
    _searchQuery = '';
    _searchResults = const [];
    _searching = false;
    _searchError = null;
  }

  void _onSearchChanged(String value) {
    final query = value.trim();
    _searchDebounce?.cancel();
    if (query.isEmpty) {
      _searchRequestId++;
      setState(() {
        _searchQuery = '';
        _searchResults = const [];
        _searching = false;
        _searchError = null;
      });
      return;
    }
    setState(() {
      _searchQuery = query;
      _searchError = null;
    });
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _searchAlbums(query);
    });
  }

  Future<void> _searchAlbums(String query) async {
    if (!mounted || query.isEmpty) return;
    final request = ++_searchRequestId;
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final albums = await _service.searchAlbums(query);
      if (!mounted || request != _searchRequestId) return;
      setState(() {
        _searchResults = albums;
        _searching = false;
      });
    } catch (e) {
      if (!mounted || request != _searchRequestId) return;
      setState(() {
        _searching = false;
        _searchResults = const [];
        _searchError = e is RemoteMusicException
            ? e.message
            : 'Could not search albums. Check your connection.';
      });
    }
  }

  Future<void> _connect() async {
    if (_connecting) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _connecting = true;
      _error = null;
    });
    try {
      await _service.connect(
        serverUrl: _urlController.text,
        username: _usernameController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      _passwordController.clear();
      setState(() {
        _connecting = false;
        _tab = 0;
        _albums = const [];
        _hasMoreAlbums = false;
        _artists = const [];
        _artistsLoaded = false;
        _artistsError = null;
        _playlists = const [];
        _playlistsLoaded = false;
        _playlistsError = null;
        _clearSearch();
      });
      await _loadAlbums();
    } on RemoteMusicException catch (e) {
      if (!mounted) return;
      setState(() {
        _connecting = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _connecting = false;
        _error = 'Could not connect to the server.';
      });
    }
  }

  Future<void> _loadAlbums() async {
    final request = ++_requestId;
    if (!mounted) return;
    setState(() {
      _loadingAlbums = true;
      _error = null;
    });
    try {
      final page = await _service.fetchAlbumsPage(
        offset: 0,
        limit: _albumPageSize,
      );
      if (!mounted || request != _requestId) return;
      setState(() {
        _albums = page.albums;
        _hasMoreAlbums = page.hasMore && page.albums.isNotEmpty;
        _loadingAlbums = false;
      });
    } catch (e) {
      if (!mounted || request != _requestId) return;
      setState(() {
        _loadingAlbums = false;
        _error = e is RemoteMusicException
            ? e.message
            : 'Could not load albums. Check your connection.';
      });
    }
  }

  Future<void> _loadMoreAlbums() async {
    if (_loadingMoreAlbums || !_hasMoreAlbums || _loadingAlbums) return;
    final request = _requestId;
    final offset = _albums.length;
    setState(() => _loadingMoreAlbums = true);
    try {
      final page = await _service.fetchAlbumsPage(
        offset: offset,
        limit: _albumPageSize,
      );
      if (!mounted || request != _requestId) return;
      setState(() {
        _albums = [..._albums, ...page.albums];
        _hasMoreAlbums = page.hasMore && page.albums.isNotEmpty;
        _loadingMoreAlbums = false;
      });
    } catch (e) {
      if (!mounted || request != _requestId) return;
      setState(() {
        _loadingMoreAlbums = false;
        _error = e is RemoteMusicException
            ? e.message
            : 'Could not load more albums. Check your connection.';
      });
    }
  }

  Future<void> _loadArtists() async {
    final request = ++_artistsRequestId;
    if (!mounted) return;
    setState(() {
      _loadingArtists = true;
      _artistsError = null;
    });
    try {
      final artists = await _service.fetchArtists();
      if (!mounted || request != _artistsRequestId) return;
      setState(() {
        _artists = artists;
        _artistsLoaded = true;
        _loadingArtists = false;
      });
    } catch (e) {
      if (!mounted || request != _artistsRequestId) return;
      setState(() {
        _loadingArtists = false;
        _artistsError = e is RemoteMusicException
            ? e.message
            : 'Could not load artists. Check your connection.';
      });
    }
  }

  Future<void> _loadPlaylists() async {
    final request = ++_playlistsRequestId;
    if (!mounted) return;
    setState(() {
      _loadingPlaylists = true;
      _playlistsError = null;
    });
    try {
      final playlists = await _service.fetchPlaylists();
      if (!mounted || request != _playlistsRequestId) return;
      setState(() {
        _playlists = playlists;
        _playlistsLoaded = true;
        _loadingPlaylists = false;
      });
    } catch (e) {
      if (!mounted || request != _playlistsRequestId) return;
      setState(() {
        _loadingPlaylists = false;
        _playlistsError = e is RemoteMusicException
            ? e.message
            : 'Could not load playlists. Check your connection.';
      });
    }
  }

  void _selectTab(int tab) {
    if (tab == _tab) return;
    setState(() => _tab = tab);
    if (tab == 0 && _albums.isEmpty && !_loadingAlbums) {
      _loadAlbums();
    } else if (tab == 1 && !_artistsLoaded && !_loadingArtists) {
      _loadArtists();
    } else if (tab == 2 && !_playlistsLoaded && !_loadingPlaylists) {
      _loadPlaylists();
    }
  }

  Future<void> _logout() async {
    ++_requestId;
    ++_artistsRequestId;
    ++_playlistsRequestId;
    _urlController.text = _service.serverUrl ?? '';
    _usernameController.text = _service.username ?? '';
    _passwordController.clear();
    await _service.logout();
    if (!mounted) return;
    setState(() {
      _albums = const [];
      _hasMoreAlbums = false;
      _loadingMoreAlbums = false;
      _loadingAlbums = false;
      _error = null;
      _tab = 0;
      _artists = const [];
      _artistsLoaded = false;
      _loadingArtists = false;
      _artistsError = null;
      _playlists = const [];
      _playlistsLoaded = false;
      _loadingPlaylists = false;
      _playlistsError = null;
      _clearSearch();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _service,
      builder: (context, child) {
        final loggedIn = _service.isLoggedIn;
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              ExpressiveAppBar(
                title: 'Jellyfin / Navidrome',
                hasLeading: true,
                actions: [
                  if (loggedIn) ...[
                    IconButton(
                      tooltip: 'Refresh',
                      onPressed: _loadingAlbums ? null : _loadAlbums,
                      icon: const Icon(Icons.refresh),
                    ),
                    IconButton(
                      tooltip: 'Log out',
                      onPressed: _logout,
                      icon: const Icon(Icons.logout),
                    ),
                  ],
                ],
              ),
              if (!loggedIn) _buildLogin(context) else ..._buildAlbums(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLogin(BuildContext context) {
    final theme = Theme.of(context);
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.dns_outlined,
                  size: 64,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 16),
                Text(
                  'Connect to your server',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'Use a Jellyfin or Navidrome (Subsonic) server.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _urlController,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  enabled: !_connecting,
                  decoration: const InputDecoration(
                    labelText: 'Server URL',
                    hintText: 'http://localhost:8096',
                    prefixIcon: Icon(Icons.link),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _usernameController,
                  autocorrect: false,
                  enabled: !_connecting,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  enabled: !_connecting,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(Icons.lock_outline),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _connect(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _connecting ? null : _connect,
                  child: _connecting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Connect'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return SegmentedButton<int>(
      segments: const [
        ButtonSegment(value: 0, label: Text('Albums')),
        ButtonSegment(value: 1, label: Text('Artists')),
        ButtonSegment(value: 2, label: Text('Playlists')),
      ],
      selected: {_tab},
      showSelectedIcon: false,
      onSelectionChanged: (selection) => _selectTab(selection.first),
    );
  }

  List<Widget> _buildAlbums(BuildContext context) {
    final theme = Theme.of(context);
    final searching = _tab == 0 && _searchQuery.isNotEmpty;
    final albums = searching ? _searchResults : _albums;
    final count = _tab == 0
        ? albums.length
        : (_tab == 1 ? _artists.length : _playlists.length);
    final loading =
        (_tab == 0 &&
            (searching ? _searching : _loadingAlbums) &&
            count == 0) ||
        (_tab == 1 && _loadingArtists && count == 0) ||
        (_tab == 2 && _loadingPlaylists && count == 0);
    final String? error = _tab == 0
        ? (searching ? _searchError : _error)
        : (_tab == 1 ? _artistsError : _playlistsError);
    final String countLabel;
    if (_tab == 0) {
      if (searching) {
        countLabel = _searching && count == 0
            ? 'Searching...'
            : (count == 1 ? '1 album' : '$count albums');
      } else {
        countLabel = _loadingAlbums && count == 0
            ? 'Loading albums...'
            : (count == 1 ? '1 album' : '$count albums');
      }
    } else if (_tab == 1) {
      countLabel = _loadingArtists && count == 0
          ? 'Loading artists...'
          : (count == 1 ? '1 artist' : '$count artists');
    } else {
      countLabel = _loadingPlaylists && count == 0
          ? 'Loading playlists...'
          : (count == 1 ? '1 playlist' : '$count playlists');
    }
    void retry() {
      if (_tab == 0) {
        if (searching) {
          _searchAlbums(_searchQuery);
        } else {
          _loadAlbums();
        }
      } else if (_tab == 1) {
        _loadArtists();
      } else {
        _loadPlaylists();
      }
    }

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_service.serverName} • ${_service.username ?? ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
              Text(
                _service.serverHost ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              _buildTabs(),
              if (_tab == 0) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _searchController,
                  autocorrect: false,
                  textInputAction: TextInputAction.search,
                  onChanged: _onSearchChanged,
                  onSubmitted: (value) {
                    _searchDebounce?.cancel();
                    final query = value.trim();
                    if (query.isNotEmpty) _searchAlbums(query);
                  },
                  decoration: InputDecoration(
                    hintText: 'Search albums',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(_clearSearch),
                          ),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(countLabel, style: theme.textTheme.titleSmall),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error, style: TextStyle(color: theme.colorScheme.error)),
              ],
            ],
          ),
        ),
      ),
      if (loading)
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: AdaptiveProgressRing()),
        )
      else if (error != null && count == 0)
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: retry, child: const Text('Retry')),
                ],
              ),
            ),
          ),
        )
      else if (count == 0)
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Text(
              _tab == 0
                  ? (searching
                        ? 'No albums match "$_searchQuery".'
                        : 'No albums found on this server.')
                  : (_tab == 1
                        ? 'No artists found on this server.'
                        : 'No playlists found on this server.'),
            ),
          ),
        )
      else if (_tab == 0)
        ..._buildAlbumList(context, albums, searching)
      else if (_tab == 1)
        _buildArtistList(context)
      else
        _buildPlaylistList(context),
    ];
  }

  List<Widget> _buildAlbumList(
    BuildContext context,
    List<RemoteAlbum> albums,
    bool searching,
  ) {
    final theme = Theme.of(context);
    final count = albums.length;
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
        sliver: SliverList.builder(
          itemCount: count,
          itemBuilder: (context, index) {
            final album = albums[index];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: LibraryTile(
                isFirst: index == 0,
                isLast: index == count - 1 && !(!searching && _hasMoreAlbums),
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
                  _albumSubtitle(album),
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
      if (!searching && _hasMoreAlbums)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Center(
              child: OutlinedButton(
                onPressed: _loadingMoreAlbums ? null : _loadMoreAlbums,
                child: _loadingMoreAlbums
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Load more'),
              ),
            ),
          ),
        ),
    ];
  }

  Widget _buildArtistList(BuildContext context) {
    final theme = Theme.of(context);
    final count = _artists.length;
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
      sliver: SliverList.builder(
        itemCount: count,
        itemBuilder: (context, index) {
          final artist = _artists[index];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: LibraryTile(
              isFirst: index == 0,
              isLast: index == count - 1,
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: RemoteCover(
                  coverUrl: artist.imageUrl,
                  width: 46,
                  height: 46,
                ),
              ),
              title: Text(
                artist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                artist.albumCount == 1
                    ? '1 album'
                    : '${artist.albumCount} albums',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Icon(FluentIcons.chevron_right_24_filled),
              onTap: () =>
                  context.push('/library/remote/artist', extra: artist),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPlaylistList(BuildContext context) {
    final theme = Theme.of(context);
    final count = _playlists.length;
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
      sliver: SliverList.builder(
        itemCount: count,
        itemBuilder: (context, index) {
          final playlist = _playlists[index];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: LibraryTile(
              isFirst: index == 0,
              isLast: index == count - 1,
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: RemoteCover(
                  coverUrl: playlist.coverUrl,
                  width: 46,
                  height: 46,
                ),
              ),
              title: Text(
                playlist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                playlist.songCount == 1
                    ? '1 song'
                    : '${playlist.songCount} songs',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Icon(FluentIcons.chevron_right_24_filled),
              onTap: () =>
                  context.push('/library/remote/playlist', extra: playlist),
            ),
          );
        },
      ),
    );
  }

  static String _albumSubtitle(RemoteAlbum album) {
    final parts = <String>[
      if (album.artist.isNotEmpty) album.artist,
      if (album.year != null) '${album.year}',
      if (album.songCount > 0)
        album.songCount == 1 ? '1 song' : '${album.songCount} songs',
    ];
    return parts.isEmpty ? 'Unknown artist' : parts.join(' • ');
  }
}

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

class RemotePlaylistPage extends StatefulWidget {
  const RemotePlaylistPage({super.key, required this.playlist});

  final RemotePlaylist playlist;

  @override
  State<RemotePlaylistPage> createState() => _RemotePlaylistPageState();
}

class _RemotePlaylistPageState extends State<RemotePlaylistPage> {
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
      final tracks = await _service.fetchPlaylistTracks(widget.playlist.id);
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
      _player.playAll(songs, queueId: 'remote-playlist:${widget.playlist.id}'),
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
    final playlist = widget.playlist;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          ExpressiveAppBar(title: playlist.name, hasLeading: true),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: RemoteCover(
                      coverUrl: playlist.coverUrl,
                      width: 88,
                      height: 88,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Playlist', style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          _tracks.isEmpty
                              ? (playlist.songCount == 1
                                    ? '1 song'
                                    : '${playlist.songCount} songs')
                              : (_tracks.length == 1
                                    ? '1 song'
                                    : '${_tracks.length} songs'),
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
                child: FilledButton(
                  onPressed: _loadTracks,
                  child: const Text('Retry'),
                ),
              ),
            )
          else if (_tracks.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: Text('No tracks in this playlist.')),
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
