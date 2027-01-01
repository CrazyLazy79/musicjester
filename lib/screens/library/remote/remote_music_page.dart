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

part 'parts/remote_album_page.dart';
part 'parts/remote_artist_page.dart';
part 'parts/remote_playlist_page.dart';
part 'parts/remote_widgets.dart';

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
        _loadingMoreAlbums = false;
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
      _loadingMoreAlbums = false;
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
