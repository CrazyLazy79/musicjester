import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gyawun/services/media_player.dart';
import 'package:gyawun/core/widgets/genre_chip_row.dart';
import 'package:gyawun/services/radio_service.dart';
import 'package:gyawun/utils/adaptive_widgets/adaptive_widgets.dart';

class RadioPage extends StatefulWidget {
  const RadioPage({super.key});

  @override
  State<RadioPage> createState() => _RadioPageState();
}

class _RadioPageState extends State<RadioPage> {
  RadioService get _service => GetIt.I<RadioService>();
  MediaPlayer get _player => GetIt.I<MediaPlayer>();

  String? _country;
  String? _genre;
  String? _language;
  List<RadioStation> _stations = const [];
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _loadStations();
  }

  Future<void> _loadStations() async {
    final request = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final stations = await _service.searchStations(
        country: _country,
        genre: _genre,
        language: _language,
      );
      if (!mounted || request != _requestId) return;
      setState(() {
        _stations = stations;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _requestId) return;
      setState(() {
        _error = e is RadioException
            ? e.message
            : 'Could not load radio stations. Check your connection.';
        _loading = false;
      });
    }
  }

  Future<void> _pickFilter({
    required String title,
    required String? current,
    required Future<List<RadioOption>> Function() loadOptions,
    required void Function(String?) apply,
  }) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => _OptionPickerSheet(
        title: title,
        selected: current,
        loadOptions: loadOptions,
      ),
    );
    if (selected == null || !mounted) return;
    final value = selected.isEmpty ? null : selected;
    if (value == current) return;
    apply(value);
    await _loadStations();
  }

  void _onStationPressed(RadioStation station, bool isCurrent) {
    if (isCurrent) {
      final player = _player.player;
      if (player.playing) {
        player.pause();
      } else {
        player.play();
      }
      return;
    }
    unawaited(_service.registerClick(station.uuid));
    unawaited(_player.playSong(station.toSong()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Radio'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _loadStations,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            children: [
              GenreChipRow(
                selectable: true,
                selectedTag: _genre,
                onGenre: (genre) {
                  _genre = _genre == genre.tag ? null : genre.tag;
                  _loadStations();
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterChip(
                        label: 'Country',
                        value: _country,
                        onPick: () => _pickFilter(
                          title: 'Country',
                          current: _country,
                          loadOptions: _service.fetchCountries,
                          apply: (value) => _country = value,
                        ),
                        onClear: () {
                          _country = null;
                          _loadStations();
                        },
                      ),
                      _FilterChip(
                        label: 'Genre',
                        value: _genre,
                        onPick: () => _pickFilter(
                          title: 'Genre',
                          current: _genre,
                          loadOptions: _service.fetchGenres,
                          apply: (value) => _genre = value,
                        ),
                        onClear: () {
                          _genre = null;
                          _loadStations();
                        },
                      ),
                      _FilterChip(
                        label: 'Language',
                        value: _language,
                        onPick: () => _pickFilter(
                          title: 'Language',
                          current: _language,
                          loadOptions: _service.fetchLanguages,
                          apply: (value) => _language = value,
                        ),
                        onClear: () {
                          _language = null;
                          _loadStations();
                        },
                      ),
                    ],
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

  Widget _buildBody() {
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
              const Icon(Icons.radio, size: 56),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: _loadStations, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_stations.isEmpty) {
      return const Center(
        child: Text('No stations found for these filters.'),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 12),
      itemCount: _stations.length,
      itemBuilder: (context, index) => _StationTile(
        station: _stations[index],
        player: _player,
        onPressed: _onStationPressed,
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.value,
    required this.onPick,
    required this.onClear,
  });

  final String label;
  final String? value;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(value ?? label, overflow: TextOverflow.ellipsis),
      selected: value != null,
      showCheckmark: false,
      tooltip: value == null ? 'Filter by ${label.toLowerCase()}' : null,
      onSelected: (_) => onPick(),
      onDeleted: value == null ? null : onClear,
      deleteIcon: const Icon(Icons.close, size: 18),
    );
  }
}

class _StationTile extends StatelessWidget {
  const _StationTile({
    required this.station,
    required this.player,
    required this.onPressed,
  });

  final RadioStation station;
  final MediaPlayer player;
  final void Function(RadioStation station, bool isCurrent) onPressed;

  @override
  Widget build(BuildContext context) {
    final details = <String>[
      if (station.country.isNotEmpty) station.country,
      if (station.codec.isNotEmpty)
        station.bitrate > 0
            ? '${station.codec} ${station.bitrate} kbps'
            : station.codec,
      if (station.tags.isNotEmpty) station.tags.take(3).join(', '),
    ];
    return ValueListenableBuilder(
      valueListenable: player.currentSongNotifier,
      builder: (context, currentSong, child) {
        final isCurrent = currentSong?.extras?['radioUuid'] == station.uuid;
        return ValueListenableBuilder(
          valueListenable: player.buttonState,
          builder: (context, buttonState, child) {
            final playing = isCurrent && buttonState == ButtonState.playing;
            return AdaptiveListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: _StationIcon(favicon: station.favicon),
                ),
              ),
              title: Text(
                station.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: details.isEmpty
                  ? null
                  : Text(
                      details.join(' • '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
              selected: isCurrent,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 8,
              ),
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              onTap: () => onPressed(station, isCurrent),
              trailing: IconButton(
                tooltip: playing ? 'Pause' : 'Play',
                icon: Icon(playing ? Icons.pause : Icons.play_arrow, size: 28),
                onPressed: () => onPressed(station, isCurrent),
              ),
            );
          },
        );
      },
    );
  }
}

class _StationIcon extends StatelessWidget {
  const _StationIcon({required this.favicon});

  final String favicon;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.radio, size: 28)),
    );
    if (favicon.isEmpty) return placeholder;
    return Image.network(
      favicon,
      width: 48,
      height: 48,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }
}

class _OptionPickerSheet extends StatefulWidget {
  const _OptionPickerSheet({
    required this.title,
    required this.selected,
    required this.loadOptions,
  });

  final String title;
  final String? selected;
  final Future<List<RadioOption>> Function() loadOptions;

  @override
  State<_OptionPickerSheet> createState() => _OptionPickerSheetState();
}

class _OptionPickerSheetState extends State<_OptionPickerSheet> {
  late Future<List<RadioOption>> _future;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _future = widget.loadOptions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _retry() {
    setState(() {
      _future = widget.loadOptions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.7;
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Choose ${widget.title.toLowerCase()}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: FutureBuilder<List<RadioOption>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: AdaptiveProgressRing());
                  }
                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            error is RadioException
                                ? error.message
                                : 'Could not load ${widget.title.toLowerCase()} list.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _retry,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }
                  final options = (snapshot.data ?? const <RadioOption>[])
                      .where(
                        (option) =>
                            _query.isEmpty ||
                            option.name.toLowerCase().contains(_query),
                      )
                      .toList();
                  return ListView.builder(
                    itemCount: options.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return ListTile(
                          leading: Icon(
                            widget.selected == null
                                ? Icons.check
                                : Icons.radio_button_unchecked,
                            size: 20,
                          ),
                          title: Text('Any ${widget.title.toLowerCase()}'),
                          onTap: () => Navigator.pop(context, ''),
                        );
                      }
                      final option = options[index - 1];
                      return ListTile(
                        leading: Icon(
                          widget.selected == option.name
                              ? Icons.check
                              : Icons.radio_button_unchecked,
                          size: 20,
                        ),
                        title: Text(option.name),
                        trailing: Text('${option.stationCount}'),
                        onTap: () => Navigator.pop(context, option.name),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
