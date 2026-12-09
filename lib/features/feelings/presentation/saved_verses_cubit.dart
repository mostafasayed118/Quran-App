import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_yahdi/core/domain/ayah_batch_lookup.dart';
import 'package:quran_yahdi/core/domain/ayah_lookup.dart';
import 'package:quran_yahdi/core/domain/ayah_ref.dart';
import 'package:quran_yahdi/core/l10n/app_localizations_digits.dart';
import 'package:quran_yahdi/core/utils/app_log.dart';
import 'package:quran_yahdi/core/utils/arabic_search.dart';
import 'package:quran_yahdi/l10n/app_localizations.dart';

import '../data/feelings_repository.dart';
import '../domain/saved_feeling_verse.dart';
import 'feeling_label.dart';
import 'feelings_state.dart';

/// One saved row as the screen renders it: the saved verse plus its resolved
/// surah:ayah reference, when the batch lookup found one.
typedef SavedVerseRow = ({SavedFeelingVerse verse, AyahRef? ref});

/// Q46: the saved list.
class SavedVersesCubit extends Cubit<SavedVersesState> {
  SavedVersesCubit(this._repo, {AyahLookup? lookup, AyahBatchLookup? batch})
    : _lookup = lookup,
      _batch = batch,
      super(const SavedVersesState.loading());

  final FeelingsRepository _repo;
  final AyahLookup? _lookup;
  final AyahBatchLookup? _batch;
  StreamSubscription<List<SavedFeelingVerse>>? _sub;
  bool _started = false;

  /// Starts the saved-list subscription once.
  ///
  /// Construction is side-effect free (the [RouteCubitScope] contract); the
  /// scope calls this exactly once from `initState`.
  Future<void> start() async {
    if (_started || isClosed) return;
    _started = true;
    _sub = _repo.watchSaved().listen(
      _onSaved,
      onError: (Object error, StackTrace stack) {
        appLog(
          'saved verses watch failed',
          name: 'quran_yahdi/feelings',
          error: error,
          stackTrace: stack,
        );
        if (isClosed) return;
        _started = false;
        emit(const SavedVersesState.failed());
      },
    );
  }

  /// Re-subscribes after a failed watch: the old subscription is cancelled
  /// first so a retry never leaves two live listeners behind.
  Future<void> retry() async {
    if (isClosed) return;
    await _sub?.cancel();
    _sub = null;
    _started = false;
    await start();
  }

  /// Sets the live search text; matching stays in this cubit.
  void setQuery(String query) {
    final current = state;
    if (current is! SavedVersesReady || current.query == query) return;
    emit(current.copyWith(query: query));
  }

  /// Sets the ordering; the screen only dispatches.
  void setSort(SavedVersesSort sort) {
    final current = state;
    if (current is! SavedVersesReady || current.sort == sort) return;
    emit(current.copyWith(sort: sort));
  }

  /// The rows the live query and ordering select.
  ///
  /// [loc] is passed per call so a runtime language switch re-renders the
  /// labels without the cubit caching a stale locale's text.
  List<SavedVerseRow> visibleRows(AppLocalizations loc) {
    final current = state;
    if (current is! SavedVersesReady) return const [];
    final prepared = prepareQuery(current.query);
    final rows = <SavedVerseRow>[
      for (final verse in current.verses)
        (verse: verse, ref: current.refs[verse.ayahId]),
    ];
    final visible = prepared.isEmpty
        ? rows
        : [
            for (final row in rows)
              if (_matches(row, prepared, loc)) row,
          ];
    if (current.sort == SavedVersesSort.newest) return visible;

    final ordered = [for (var i = 0; i < visible.length; i++) (i, visible[i])];
    ordered.sort((a, b) {
      final refA = a.$2.ref;
      final refB = b.$2.ref;
      if (refA == null || refB == null) {
        // Unresolved rows keep their relative order, after the resolved ones.
        if (refA != refB) return refA == null ? 1 : -1;
        return a.$1 - b.$1;
      }
      final bySurah = refA.surahId.compareTo(refB.surahId);
      if (bySurah != 0) return bySurah;
      final byAyah = refA.numberInSurah.compareTo(refB.numberInSurah);
      if (byAyah != 0) return byAyah;
      return a.$1 - b.$1;
    });
    return [for (final entry in ordered) entry.$2];
  }

  bool _matches(SavedVerseRow row, String prepared, AppLocalizations loc) {
    final buffer = StringBuffer(
      normalizeArabic(feelingLabel(loc, row.verse.feeling.value)).toLowerCase(),
    );
    final ref = row.ref;
    if (ref != null) {
      buffer
        ..write(' ')
        ..write(normalizeArabic(ref.textUthmani).toLowerCase())
        ..write(' ${ref.surahId}:${ref.numberInSurah}')
        ..write(' ${loc.number(ref.surahId)}:${loc.number(ref.numberInSurah)}');
    }
    return matchesPrepared(buffer.toString(), prepared);
  }

  /// Resolves the whole saved list in one batch read, then emits the labels
  /// with it. A rebuild no longer re-queries one ayah per visible row.
  ///
  /// [batch] is optional for the frozen doubles that only implement
  /// `AyahLookup`; that path stays per-id but lives here, never in the widget.
  Future<void> _onSaved(List<SavedFeelingVerse> verses) async {
    final refs = <int, AyahRef>{};
    try {
      final batch = _batch;
      if (batch != null) {
        final ids = [for (final verse in verses) verse.ayahId];
        if (ids.isNotEmpty) {
          for (final ayah in await batch.ayahsByIds(ids)) {
            refs[ayah.id] = AyahRef(
              surahId: ayah.surahId,
              numberInSurah: ayah.numberInSurah,
              textUthmani: ayah.textUthmani,
            );
          }
        }
      } else {
        final lookup = _lookup;
        if (lookup != null) {
          for (final verse in verses) {
            final ref = await lookup.ayahRefById(verse.ayahId);
            if (ref != null) refs[verse.ayahId] = ref;
          }
        }
      }
    } on Object catch (error, stackTrace) {
      appLog(
        'saved verse refs resolve failed',
        name: 'quran_yahdi/feelings',
        error: error,
        stackTrace: stackTrace,
      );
    }
    if (isClosed) return;
    final current = state;
    emit(
      SavedVersesState.ready(
        verses: verses,
        refs: Map.unmodifiable(refs),
        query: current is SavedVersesReady ? current.query : '',
        sort: current is SavedVersesReady
            ? current.sort
            : SavedVersesSort.newest,
      ),
    );
  }

  /// Deletes one saved row; false when the write failed (the screen toasts
  /// it) instead of surfacing an unhandled async error.
  Future<bool> delete(int id) async {
    try {
      await _repo.delete(id);
      return true;
    } on Object catch (error, stackTrace) {
      appLog(
        'saved verse delete failed',
        name: 'quran_yahdi/feelings',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
