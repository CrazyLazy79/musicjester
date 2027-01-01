import 'package:bloc/bloc.dart';
import 'package:meta/meta.dart';
import 'package:yt_music/ytmusic.dart';

part 'browse_state.dart';

class BrowseCubit extends Cubit<BrowseState> {
  final YTMusic _ytMusic;
  final Map<String, dynamic> endpoint;
  int _loadId = 0;
  BrowseCubit(this._ytMusic, {required this.endpoint}) : super(BrowseLoading());

  Future<void> fetch() async {
    if (isClosed) return;
    final loadId = ++_loadId;
    emit(const BrowseLoading());
    try {
      final feed = await _ytMusic.browse(body: endpoint, limit: 2);
      if (isClosed || loadId != _loadId) return;
      final rawSections = feed['sections'];
      final rawHeader = feed['header'];
      final rawContinuation = feed['continuation'];
      emit(
        BrowseSuccess(
          header: rawHeader is Map ? rawHeader : const {},
          sections: rawSections is List ? rawSections : const [],
          continuation: rawContinuation is String ? rawContinuation : null,
          loadingMore: false,
        ),
      );
    } catch (e, st) {
      if (isClosed || loadId != _loadId) return;
      emit(BrowseError(e.toString(), st.toString()));
    }
  }

  Future<void> fetchNext() async {
    final current = state;
    if (isClosed || current is! BrowseSuccess) return;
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
        BrowseSuccess(
          header: current.header,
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
