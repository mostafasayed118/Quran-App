import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_yahdi/core/utils/app_log.dart';

import '../../data/ayah_source.dart';
import '../../data/bookmark_pager.dart';
import '../../data/verse_mapping.dart';
import 'bookmarks_state.dart';

/// The bookmarks screen: the user's bookmarked ayahs, newest first.
///
/// With a [BookmarkPager] the list is keyset-paged: the first page stays live
/// and older pages are appended below it. Without one it keeps the original
/// live full-list stream. The constructor is side-effect free and does no
/// work; [start] subscribes to the live stream.
class BookmarksCubit extends Cubit<BookmarksState> {
  BookmarksCubit(this._repo, {BookmarkPager? pager, BookmarkCountSource? count})
    : _pager = pager,
      _count = count,
      super(const BookmarksState.loading());

  /// Starts the route-scoped load; the constructor intentionally does no
  /// work. The route scope calls this once, from the widget lifecycle.
  Future<void> start() async {
    if (_sub != null || _pageSub != null) return;
    final pager = _pager;
    if (pager == null) {
      _sub = _repo.watchBookmarkEntries().listen(_onEntries, onError: _onError);
    } else {
      _pageSub = pager.watchFirstPage().listen(_onPage, onError: _onError);
    }
    unawaited(_queueCountRefresh());
  }

  /// Re-subscribes after a failure; [start]'s guard keeps a retry a no-op
  /// while the failed subscriptions are still assigned.
  Future<void> reload() async {
    await _sub?.cancel();
    _sub = null;
    await _pageSub?.cancel();
    _pageSub = null;
    if (!isClosed) emit(const BookmarksState.loading());
    await start();
  }

  final AyahSource _repo;
  final BookmarkPager? _pager;
  final BookmarkCountSource? _count;
  StreamSubscription<List<BookmarkEntry>>? _sub;
  StreamSubscription<BookmarkPage>? _pageSub;

  /// Live first page (newest bookmarks).
  List<BookmarkEntry> _first = const [];
  bool _firstHasMore = false;

  /// Older pages appended by [loadMore].
  final List<BookmarkEntry> _older = [];
  bool _olderHasMore = false;

  /// The last exact count read; carried into every emitted state.
  int? _total;

  /// Whether a count read is in flight, and whether another one is owed.
  ///
  /// The live list re-emits on every bookmark change (including a star toggled
  /// in the reader while this route stays mounted), so bursts collapse into
  /// one read plus at most one follow-up.
  bool _countRefreshing = false;
  bool _countRefreshOwed = false;

  /// Removes the bookmark of [ayahId]; a row that is already unbookmarked
  /// stays removed (the reader star keeps the toggle).
  ///
  /// Returns whether the delete landed. The screen confirms it, and an
  /// unhandled repository error would otherwise leave the row on screen with
  /// no explanation.
  Future<bool> remove(int ayahId) async {
    try {
      await _repo.deleteBookmark(ayahId);
    } on Object catch (error, stackTrace) {
      appLog(
        'delete bookmark failed',
        name: 'quran_yahdi/bookmarks',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
    if (isClosed) return false;
    _first = [
      for (final entry in _first)
        if (entry.ayah.id != ayahId) entry,
    ];
    _older.removeWhere((entry) => entry.ayah.id == ayahId);
    _emit();
    unawaited(_queueCountRefresh());
    return true;
  }

  /// Reads the exact count when the cubit holds a count source; a failure is
  /// logged and leaves the header without a total rather than failing the
  /// screen.
  Future<void> _refreshCount() async {
    final source = _count;
    if (source == null) return;
    try {
      final total = await source.bookmarkCount();
      if (isClosed) return;
      _total = total;
      final current = state;
      if (current is BookmarksReady) {
        emit(current.copyWith(bookmarkCount: total));
      }
    } on Object catch (error, stackTrace) {
      appLog(
        'bookmark count failed',
        name: 'quran_yahdi/bookmarks',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Coalesces count refreshes: one read in flight, at most one owed.
  ///
  /// The live stream re-emits on every bookmark change, including a star
  /// toggled in the reader while this route stays mounted beneath it.
  Future<void> _queueCountRefresh() async {
    if (_count == null || isClosed) return;
    if (_countRefreshing) {
      _countRefreshOwed = true;
      return;
    }
    _countRefreshing = true;
    try {
      do {
        _countRefreshOwed = false;
        await _refreshCount();
      } while (_countRefreshOwed && !isClosed);
    } finally {
      _countRefreshing = false;
    }
  }

  /// Appends the next older page; a no-op while there is none.
  Future<void> loadMore() async {
    final pager = _pager;
    final current = state;
    if (pager == null ||
        current is! BookmarksReady ||
        !current.hasMore ||
        current.loadingMore ||
        current.moreFailed ||
        current.lastBookmarkId <= 0) {
      return;
    }
    emit(current.copyWith(loadingMore: true, moreFailed: false));
    try {
      final page = await pager.entriesBefore(current.lastBookmarkId);
      if (isClosed) return;
      final known = {
        for (final entry in _first) entry.bookmarkId,
        for (final entry in _older) entry.bookmarkId,
      };
      for (final entry in page.entries) {
        if (known.add(entry.bookmarkId)) _older.add(entry);
      }
      _olderHasMore = page.hasMore;
      _emit();
    } on Object catch (error, stackTrace) {
      appLog(
        'bookmark page failed',
        name: 'quran_yahdi/bookmarks',
        error: error,
        stackTrace: stackTrace,
      );
      if (isClosed) return;
      final latest = state;
      if (latest is! BookmarksReady) return;
      emit(latest.copyWith(loadingMore: false, moreFailed: true));
    }
  }

  /// Reissues the failed older page; a no-op unless the last page failed.
  ///
  /// [loadMore] refuses while [BookmarksReady.moreFailed] is set, so the
  /// caller clears the flag first and then runs the normal paging path.
  Future<void> retryMore() async {
    final current = state;
    if (current is! BookmarksReady ||
        !current.moreFailed ||
        current.loadingMore) {
      return;
    }
    emit(current.copyWith(moreFailed: false));
    await loadMore();
  }

  void _emit({bool loadingMore = false}) {
    if (isClosed) return;
    final firstIds = {for (final entry in _first) entry.ayah.id};
    final entries = [
      for (final entry in _first) entry.ayah.toVerse(),
      for (final entry in _older)
        if (!firstIds.contains(entry.ayah.id)) entry.ayah.toVerse(),
    ];
    final current = state;
    emit(
      BookmarksState.ready(
        entries: entries,
        lastBookmarkId: _cursor(),
        hasMore: _hasMore(),
        loadingMore: loadingMore,
        moreFailed: current is BookmarksReady && current.moreFailed,
        bookmarkCount: _total,
      ),
    );
  }

  int _cursor() {
    if (_older.isNotEmpty) return _older.last.bookmarkId;
    if (_first.isNotEmpty) return _first.last.bookmarkId;
    return 0;
  }

  bool _hasMore() => _older.isNotEmpty ? _olderHasMore : _firstHasMore;

  void _onEntries(List<BookmarkEntry> entries) {
    if (isClosed) return;
    emit(
      BookmarksState.ready(
        entries: entries.map((e) => e.ayah.toVerse()).toList(),
        bookmarkCount: _total,
      ),
    );
    unawaited(_queueCountRefresh());
  }

  void _onPage(BookmarkPage page) {
    if (isClosed) return;
    final previousFirst = _first;
    final previousFirstHasMore = _firstHasMore;
    _first = page.entries;
    _firstHasMore = page.hasMore;
    _alignOlderWithFirstPage(previousFirst, previousFirstHasMore);
    final current = state;
    _emit(loadingMore: current is BookmarksReady && current.loadingMore);
    unawaited(_queueCountRefresh());
  }

  /// Keeps [_older] ordered directly below the new page-1 window.
  ///
  /// Older pages are fetched strictly below the cursor that existed when the
  /// fetch ran. A new bookmark shifts page 1, so the row that drops off its
  /// end is in neither list; carry those rows into the head of [_older], where
  /// they are newer than everything already there. Rows the new window already
  /// covers are dropped instead: a delete pulls an older row up into page 1.
  void _alignOlderWithFirstPage(
    List<BookmarkEntry> previousFirst,
    bool previousFirstHasMore,
  ) {
    final floorId = _first.isEmpty ? null : _first.last.bookmarkId;
    if (floorId == null) {
      _older.clear();
      return;
    }
    _older.removeWhere((entry) => entry.bookmarkId >= floorId);
    final firstIds = {for (final entry in _first) entry.bookmarkId};
    final carried = [
      for (final entry in previousFirst)
        if (entry.bookmarkId < floorId && !firstIds.contains(entry.bookmarkId))
          entry,
    ];
    if (carried.isEmpty) return;
    final hadOlder = _older.isNotEmpty;
    _older.insertAll(0, carried);
    // With no older page fetched yet, [_hasMore] now reads this flag: the rows
    // below the carried ones are exactly the ones page 1 reported.
    if (!hadOlder) _olderHasMore = previousFirstHasMore;
  }

  void _onError(Object error, StackTrace stackTrace) {
    appLog(
      'bookmarks stream failed',
      name: 'quran_yahdi/bookmarks',
      error: error,
      stackTrace: stackTrace,
    );
    if (isClosed) return;
    emit(const BookmarksState.failed());
  }

  /// Cancels the bookmark subscriptions before closing the cubit.
  @override
  Future<void> close() async {
    await _sub?.cancel();
    await _pageSub?.cancel();
    return super.close();
  }
}
