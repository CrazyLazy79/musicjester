import 'package:bloc/bloc.dart';
import 'package:meta/meta.dart';
import 'package:yt_music/ytmusic.dart';

part 'chip_state.dart';

class ChipCubit extends Cubit<ChipState> {
  final YTMusic _ytMusic;
  final Map<String, dynamic> endpoint;
  final String? searchQuery;
  int _loadId = 0;
  ChipCubit(this._ytMusic, {required this.endpoint, this.searchQuery})
    : super(ChipLoading());

  Future<void> fetch() async {
    if (isClosed) return;
    final loadId = ++_loadId;
    emit(const ChipLoading());
    final query = searchQuery?.trim() ?? '';
    try {
      final feed = await _ytMusic.browse(body: endpoint);
      if (isClosed || loadId != _loadId) return;
      final sections = feed['sections'];
      if (_hasContent(sections)) {
        final continuation = feed['continuation'];
        _emitSuccess(
          sections as List,
          continuation is String ? continuation : null,
          loadId: loadId,
        );
        return;
      }
      if (query.isEmpty) {
        emit(const ChipError(ChipErrorType.nothingToShow));
        return;
      }
    } catch (_) {
      if (isClosed || loadId != _loadId) return;
      if (query.isEmpty) {
        emit(const ChipError(ChipErrorType.page));
        return;
      }
    }
    await _loadSearch(query, loadId);
  }

  Future<void> _loadSearch(String query, int loadId) async {
    try {
      final feed = await _ytMusic.search(query);
      if (isClosed || loadId != _loadId) return;
      final rawSections = feed['sections'];
      final sections = (rawSections is List ? rawSections : const [])
          .map(
            (section) => section is Map
                ? {...section, 'viewType': 'SINGLE_COLUMN'}
                : section,
          )
          .toList();
      if (_hasContent(sections)) {
        _emitSuccess(sections, null, loadId: loadId);
        return;
      }
    } catch (_) {
      // Show a friendly message below.
    }
    if (isClosed || loadId != _loadId) return;
    emit(const ChipError(ChipErrorType.genre));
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

  void _emitSuccess(
    List sections,
    String? continuation, {
    required int loadId,
  }) {
    if (isClosed || loadId != _loadId) return;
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
    if (isClosed || current is! ChipSuccess) return;
    if (current.loadingMore || current.continuation == null) return;
    final loadId = _loadId;
    emit(current.copyWith(loadingMore: true));
    try {
      final feed = await _ytMusic.browseContinuation(
        additionalParams: current.continuation!,
      );
      if (isClosed || loadId != _loadId) return;
      final nextSections = feed['sections'];
      final rawContinuation = feed['continuation'];
      emit(
        ChipSuccess(
          sections: [
            ...current.sections,
            if (nextSections is List) ...nextSections,
          ],
          continuation: rawContinuation is String ? rawContinuation : null,
          loadingMore: false,
        ),
      );
    } catch (_) {
      if (isClosed || loadId != _loadId) return;
      emit(current.copyWith(loadingMore: false));
    }
  }
}
