import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:gyawun/services/ytmusic_config.dart';
import 'package:meta/meta.dart';
import 'package:yt_music/ytmusic.dart';

part 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final YTMusic _ytMusic;
  final SettingsManager? _settings;
  String? _feedKey;
  int _loadId = 0;

  HomeCubit(this._ytMusic, {SettingsManager? settings})
    : _settings = settings,
      super(HomeLoading()) {
    final settings = _settings;
    if (settings != null) {
      _feedKey = _feedSignature(settings);
      settings.addListener(_onSettingsChanged);
    }
  }

  String _feedSignature(SettingsManager settings) =>
      '${settings.countryMusicFirst}:'
      '${settings.location['value']}:'
      '${settings.language['value']}';

  void _onSettingsChanged() {
    final settings = _settings;
    if (settings == null || isClosed) return;
    final next = _feedSignature(settings);
    if (next == _feedKey) return;
    _feedKey = next;
    unawaited(fetch());
  }

  Future<List?> _sectionsForFeed(Object? rawSections) async {
    if (rawSections is! List || rawSections.isEmpty) return null;
    final sections = List.of(rawSections);
    final countrySection = await _fetchCountrySection();
    if (countrySection != null) sections.insert(0, countrySection);
    return sections;
  }

  Future<Map<String, dynamic>?> _fetchCountrySection() async {
    final settings = _settings;
    if (settings == null || !settings.countryMusicFirst) return null;
    final countryName = (settings.location['name'] ?? '').trim();
    if (countryName.isEmpty) return null;
    try {
      final result = await _ytMusic.search(
        'Top songs in $countryName',
        filter: 'songs',
        limit: 10,
      );
      final contents = <Map<String, dynamic>>[];
      final rawSections = result['sections'];
      if (rawSections is List) {
        for (final section in rawSections) {
          if (section is! Map) continue;
          final items = section['contents'];
          if (items is! List) continue;
          for (final item in items) {
            if (item is! Map || item['videoId'] == null) continue;
            contents.add(Map<String, dynamic>.from(item));
            if (contents.length >= 10) break;
          }
          if (contents.length >= 10) break;
        }
      }
      if (contents.isEmpty) return null;
      return {
        'countrySection': countryName,
        'viewType': 'ROW',
        'contents': contents,
      };
    } catch (_) {
      return null;
    }
  }

  Future<void> _refreshConfigIfMissing() async {
    if (hasCompleteYTMusicConfig(_ytMusic.config)) return;
    final settings = _settings;
    final language = settings?.language['value'] ?? _ytMusic.config.language;
    final location = settings?.location['value'] ?? _ytMusic.config.location;
    final config = await refreshMissingYTMusicConfig(
      _ytMusic,
      language: language,
      location: location,
    );
    if (config == null) return;
    settings?.visitorId = config.visitorData;
    settings?.apiKey = config.apiKey;
    settings?.clientName = config.clientName;
    settings?.clientVersion = config.clientVersion;
  }

  Future<void> _load({bool showLoading = false}) async {
    final loadId = ++_loadId;
    if (showLoading) emit(const HomeLoading());
    try {
      await _refreshConfigIfMissing();
      if (isClosed || loadId != _loadId) return;
      final feed = await _ytMusic.browse();
      final sections = await _sectionsForFeed(feed['sections']);
      if (isClosed || loadId != _loadId) return;
      if (sections == null) {
        emit(const HomeError());
        return;
      }
      emit(
        HomeSuccess(
          chips: feed['chips'] ?? [],
          sections: sections,
          continuation: feed['continuation'],
          loadingMore: false,
        ),
      );
    } catch (_) {
      if (isClosed || loadId != _loadId) return;
      emit(const HomeError());
    }
  }

  Future<void> fetch() => _load(showLoading: true);

  Future<void> refresh() => _load();

  Future<void> fetchNext() async {
    final current = state;
    if (current is! HomeSuccess) return;
    if (current.loadingMore || current.continuation == null) return;
    final loadId = _loadId;
    emit(current.copyWith(loadingMore: true));
    try {
      final feed = await _ytMusic.browseContinuation(
        additionalParams: current.continuation!,
      );
      if (isClosed || loadId != _loadId) return;
      emit(
        HomeSuccess(
          chips: current.chips,
          sections: [...current.sections, ...feed['sections']],
          continuation: feed['continuation'],
          loadingMore: false,
        ),
      );
    } catch (_) {
      if (isClosed || loadId != _loadId) return;
      emit(current.copyWith(loadingMore: false));
    }
  }

  @override
  Future<void> close() {
    _settings?.removeListener(_onSettingsChanged);
    return super.close();
  }
}
