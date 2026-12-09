import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_yahdi/core/utils/app_log.dart';

import '../data/feelings_repository.dart';
import '../domain/feeling.dart';
import '../domain/saved_feeling_verse.dart';
import 'feelings_state.dart';

// One import keeps the four cubits of this feature together: the router and
// the frozen doubles construct them side by side, and a barrel means the split
// below is invisible to them.
export 'feeling_verses_cubit.dart';
export 'saved_verses_cubit.dart';
export 'verse_detail_cubit.dart';

/// Q43: catalog, hero and the live saved count.
class FeelingsCubit extends Cubit<FeelingsState> {
  FeelingsCubit(this._repo) : super(const FeelingsState.loading());

  final FeelingsRepository _repo;
  StreamSubscription<List<SavedFeelingVerse>>? _sub;
  bool _started = false;

  /// Subscribes to the saved table so the hero count stays live: a save or
  /// unsave from any screen moves this count without re-entering the route.
  ///
  /// Completes after the first emission, preserving the old contract that a
  /// started cubit is already ready (the widget tests rely on it); the
  /// subscription stays open afterwards for live updates.
  Future<void> start() async {
    if (_started || isClosed) return;
    _started = true;
    final first = Completer<void>();
    _sub = _repo.watchSaved().listen(
      (saved) {
        _onSaved(saved);
        if (!first.isCompleted) first.complete();
      },
      onError: (Object error, StackTrace stackTrace) {
        _onError(error, stackTrace);
        if (!first.isCompleted) first.complete();
      },
      onDone: () {
        if (first.isCompleted) return;
        first.complete();
        _started = false;
        _sub = null;
        if (!isClosed) emit(const FeelingsState.failed());
      },
    );
    await first.future;
  }

  void _onSaved(List<SavedFeelingVerse> saved) {
    if (isClosed) return;
    final count = saved.length;
    final current = state;
    if (current is FeelingsReady) {
      if (current.savedVerseCount == count) return;
      emit(current.copyWith(savedVerseCount: count));
      return;
    }
    emit(
      FeelingsState.ready(
        feelings: FeelingsCatalog.ordered,
        savedVerseCount: count,
      ),
    );
  }

  void _onError(Object error, StackTrace stackTrace) {
    appLog(
      'feelings load failed',
      name: 'quran_yahdi/feelings',
      error: error,
      stackTrace: stackTrace,
    );
    if (isClosed) return;
    // The watch is dead; let the screen's retry subscribe again.
    _started = false;
    final sub = _sub;
    _sub = null;
    unawaited(sub?.cancel());
    // From Ready too: a dead watch must not leave a stale list on screen
    // with no way to retry.
    emit(const FeelingsState.failed());
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
