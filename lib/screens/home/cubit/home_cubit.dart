import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:gyawun/services/settings_manager.dart';
import 'package:meta/meta.dart';
import 'package:yt_music/ytmusic.dart';

part 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final YTMusic _ytMusic;
  final SettingsManager? _settings;
  String? _feedKey;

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
        'Popular $countryName music',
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

  Future<void> _load({bool showLoading = false}) async {
    if (showLoading) emit(const HomeLoading());
    try {
      final feed = await _ytMusic.browse();
      final sections = await _sectionsForFeed(feed['sections']);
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
      emit(const HomeError());
    }
  }

  Future<void> fetch() => _load(showLoading: true);

  Future<void> refresh() => _load();

  Future<void> fetchNext() async {
    final current = state;
    if (current is! HomeSuccess) return;
    if (current.loadingMore || current.continuation == null) return;
    emit(current.copyWith(loadingMore: true));
    try {
      final feed = await _ytMusic.browseContinuation(
        additionalParams: current.continuation!,
      );
      emit(
        HomeSuccess(
          chips: current.chips,
          sections: [...current.sections, ...feed['sections']],
          continuation: feed['continuation'],
          loadingMore: false,
        ),
      );
    } catch (_) {
      emit(current.copyWith(loadingMore: false));
    }
  }

  @override
  Future<void> close() {
    _settings?.removeListener(_onSettingsChanged);
    return super.close();
  }
}
