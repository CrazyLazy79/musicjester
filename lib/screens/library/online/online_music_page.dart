import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/core/widgets/genre_chip_row.dart';
import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/services/online_music_service.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/utils/adaptive_widgets/adaptive_widgets.dart';

class OnlineMusicPage extends StatefulWidget {
  const OnlineMusicPage({super.key});

  @override
  State<OnlineMusicPage> createState() => _OnlineMusicPageState();
}

class _OnlineMusicPageState extends State<OnlineMusicPage> {
  OnlineMusicService get _service => GetIt.I<OnlineMusicService>();
  MediaPlayer get _player => GetIt.I<MediaPlayer>();

  final TextEditingController _controller = TextEditingController();
  OnlineSource _source = OnlineSource.audius;
  List<OnlineTrack> _tracks = const [];
  bool _loading = true;
  String? _error;
  String? _resolvingId;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _controller.text = 'rock';
    _search();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final request = ++_requestId;
    final query = _controller.text.trim();
    if (query.isEmpty ||
        (_source == OnlineSource.jamendo && !_service.hasJamendoKey)) {
      if (!mounted) return;
      setState(() {
        _tracks = const [];
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tracks = await _service.search(_source, query);
      if (!mounted || request != _requestId) return;
      setState(() {
        _tracks = tracks;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _requestId) return;
      setState(() {
        _error = e is OnlineMusicException
            ? e.message
            : S.of(context).Could_Not_Load_Online(_source.label);
        _tracks = const [];
        _loading = false;
      });
    }
  }

  Future<void> _play(OnlineTrack track) async {
    if (_resolvingId != null) return;
    setState(() => _resolvingId = track.id);
    try {
      final url = await _service.resolveStreamUrl(track);
      if (url == null || url.isEmpty) {
        throw const OnlineMusicException('No audio file found for this track.');
      }
      await _player.playSong(track.toSong(streamUrl: url));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is OnlineMusicException
                  ? e.message
                  : S.of(context).Could_Not_Play_Track,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _resolvingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.of(context).Free_Music)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: InputDecoration(
                    hintText: S.of(context).Search_Online_Hint,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      tooltip: S.of(context).Search,
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: _search,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  scrollDirection: Axis.horizontal,
                  itemCount: OnlineSource.values.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final source = OnlineSource.values[index];
                    return ChoiceChip(
                      label: Text(source.label),
                      selected: _source == source,
                      onSelected: (_) {
                        if (_source == source) return;
                        setState(() => _source = source);
                        _search();
                      },
                    );
                  },
                ),
              ),
              GenreChipRow(
                onGenre: (genre) {
                  _controller.text = genre.searchQuery;
                  _search();
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _source.note,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editJamendoKey() async {
    final saved = GetIt.I.isRegistered<SettingsManager>()
        ? GetIt.I<SettingsManager>().jamendoClientId
        : null;
    final controller = TextEditingController(text: saved ?? '');
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(S.of(context).Jamendo_Client_Id_Title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.of(context).Jamendo_Client_Id_Help),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(labelText: S.of(context).Client_Id),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(S.of(context).Cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(S.of(context).Save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || !mounted) return;
    if (GetIt.I.isRegistered<SettingsManager>()) {
      GetIt.I<SettingsManager>().jamendoClientId = value;
    }
    if (!mounted) return;
    setState(() {});
    await _search();
  }

  Widget _buildJamendoKey() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.key, size: 56),
            const SizedBox(height: 12),
            Text(
              S.of(context).Jamendo_Needs_Client_Id,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _editJamendoKey,
              child: Text(S.of(context).Add_Client_Id),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_source == OnlineSource.jamendo && !_service.hasJamendoKey) {
      return _buildJamendoKey();
    }
    if (_loading) {
      return const Center(child: AdaptiveProgressRing());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.music_off, size: 56),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _search,
                child: Text(S.of(context).Retry),
              ),
            ],
          ),
        ),
      );
    }
    if (_tracks.isEmpty) {
      return Center(child: Text(S.of(context).No_Online_Songs_Found));
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 12),
      itemCount: _tracks.length,
      itemBuilder: (context, index) {
        final track = _tracks[index];
        final thumb = track.thumbnail ?? '';
        return AdaptiveListTile(
          onTap: () => _play(track),
          leading: SizedBox(
            width: 48,
            height: 48,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: thumb.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: thumb,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) =>
                          const Icon(Icons.music_note),
                    )
                  : const Icon(Icons.music_note),
            ),
          ),
          title: Text(
            track.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            [
              if (track.artist.isNotEmpty) track.artist,
              if (track.source.isPreviewOnly) S.of(context).Preview_30s,
            ].join(' • '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: _resolvingId == track.id
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
        );
      },
    );
  }
}
