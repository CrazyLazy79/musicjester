import 'package:bloc/bloc.dart';
import 'package:meta/meta.dart';
import 'package:yt_music/ytmusic.dart';

part 'chip_state.dart';

class ChipCubit extends Cubit<ChipState> {
  final YTMusic _ytMusic;
  final Map<String, dynamic> endpoint;
  final String? searchQuery;
  ChipCubit(this._ytMusic, {required this.endpoint, this.searchQuery})
    : super(ChipLoading());

  Future<void> fetch() async {
    emit(const ChipLoading());
    final query = searchQuery?.trim() ?? '';
    try {
      final feed = await _ytMusic.browse(body: endpoint);
      final sections = feed['sections'];
      if (_hasContent(sections)) {
        _emitSuccess(sections, feed['continuation'] as String?);
        return;
      }
      if (query.isEmpty) {
        emit(const ChipError('Nothing to show here.'));
        return;
      }
    } catch (_) {
      if (query.isEmpty) {
        emit(
          const ChipError(
            'Could not load this page. Check your connection and try again.',
          ),
        );
        return;
      }
    }
    await _loadSearch(query);
  }

  Future<void> _loadSearch(String query) async {
    try {
      final feed = await _ytMusic.search(query);
      final sections = (feed['sections'] as List? ?? [])
          .map(
            (section) =>
                section is Map ? {...section, 'viewType': 'SINGLE_COLUMN'} : section,
          )
          .toList();
      if (_hasContent(sections)) {
        _emitSuccess(sections, null);
        return;
      }
    } catch (_) {
      // Show a friendly message below.
    }
    emit(
      const ChipError(
        'Could not load this genre. Check your connection and try again.',
      ),
    );
  }

  bool _hasContent(dynamic sections) {
    return sections is List &&
        sections.any(
          (section) =>
              section is Map &&
              section['contents'] is List &&
              (section['contents'] as List).isNotEmpty,
        );
  }

  void _emitSuccess(List sections, String? continuation) {
    emit(
      ChipSuccess(
        sections: sections,
        continuation: continuation,
        loadingMore: false,
      ),
    );
  }

  Future<void> fetchNext() async {
    final current = state;
    if (current is! ChipSuccess) return;
    if (current.loadingMore || current.continuation == null) return;
    emit(current.copyWith(loadingMore: true));
    try {
      final feed = await _ytMusic.browseContinuation(
        additionalParams: current.continuation!,
      );
      _emitSuccess(
        [...current.sections, ...feed['sections'] ?? []],
        feed['continuation'] as String?,
      );
    } catch (_) {
      emit(current.copyWith(loadingMore: false));
    }
  }
}
