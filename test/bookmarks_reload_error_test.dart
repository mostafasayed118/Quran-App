import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/quran/data/ayah_source.dart';
import 'package:quran_yahdi/features/quran/data/bookmark_pager.dart';
import 'package:quran_yahdi/features/quran/presentation/bookmarks/bookmarks_cubit.dart';
import 'package:quran_yahdi/features/quran/presentation/bookmarks/bookmarks_state.dart';

BookmarkEntry _entry({required int bookmarkId, required int ayahId}) =>
    BookmarkEntry(
      bookmarkId: bookmarkId,
      ayah: Ayah(
        id: ayahId,
        surahId: 1,
        numberInSurah: ayahId,
        juz: 1,
        page: 1,
        textUthmani: 'text $ayahId',
        textImlaei: 'text $ayahId',
        sajda: false,
      ),
    );

class _FakeAyahSource implements AyahSource {
  final controller = StreamController<List<BookmarkEntry>>.broadcast();

  @override
  Stream<List<BookmarkEntry>> watchBookmarkEntries() => controller.stream;

  @override
  Future<Ayah?> ayahById(int ayahId) async => null;

  @override
  Future<List<Ayah>> ayahsForRange(int s, int f, int t) async => const [];

  @override
  Future<void> deleteBookmark(int ayahId) async {}

  @override
  Future<Surah?> surahById(int surahId) async => null;

  @override
  Future<List<Ayah>> surahAyahs(int surahId) async => const [];

  @override
  Future<Ayah?> ayahBySurahAndNumber(int s, int n) async => null;

  @override
  Future<void> toggleBookmark(int ayahId) async {}

  @override
  Stream<Set<int>> watchBookmarkedIds() => const Stream<Set<int>>.empty();
}

class _FakePager implements BookmarkPager {
  final controller = StreamController<BookmarkPage>.broadcast();

  @override
  Stream<BookmarkPage> watchFirstPage({int limit = kBookmarkPageSize}) =>
      controller.stream;

  @override
  Future<BookmarkPage> entriesBefore(
    int b, {
    int limit = kBookmarkPageSize,
  }) async => const BookmarkPage(entries: [], hasMore: false);
}

class _ThrowingCount implements BookmarkCountSource {
  @override
  Future<int> bookmarkCount() async => throw StateError('count failed');
}

void main() {
  group('stream failure and reload', () {
    test('an entries stream error fails the state, reload recovers', () async {
      final source = _FakeAyahSource();
      addTearDown(source.controller.close);
      final cubit = BookmarksCubit(source);
      addTearDown(cubit.close);

      await cubit.start();
      source.controller.addError(StateError('db gone'));
      await pumpEventQueue();

      expect(cubit.state, isA<BookmarksFailed>());

      await cubit.reload();
      expect(cubit.state, isA<BookmarksLoading>());

      source.controller.add([_entry(bookmarkId: 1, ayahId: 42)]);
      await pumpEventQueue();

      final ready = cubit.state as BookmarksReady;
      expect(ready.entries.map((v) => v.id), [42]);
    });

    test(
      'a first-page stream error fails, reload resubscribes the pager',
      () async {
        final pager = _FakePager();
        addTearDown(pager.controller.close);
        final cubit = BookmarksCubit(_FakeAyahSource(), pager: pager);
        addTearDown(cubit.close);

        await cubit.start();
        pager.controller.addError(StateError('db gone'));
        await pumpEventQueue();
        expect(cubit.state, isA<BookmarksFailed>());

        await cubit.reload();
        expect(cubit.state, isA<BookmarksLoading>());

        pager.controller.add(
          BookmarkPage(
            entries: [_entry(bookmarkId: 2, ayahId: 7)],
            hasMore: false,
          ),
        );
        await pumpEventQueue();

        final ready = cubit.state as BookmarksReady;
        expect(ready.entries.map((v) => v.id), [7]);
      },
    );

    test(
      'a failing count read leaves the list ready without a total',
      () async {
        final source = _FakeAyahSource();
        addTearDown(source.controller.close);
        final cubit = BookmarksCubit(source, count: _ThrowingCount());
        addTearDown(cubit.close);

        await cubit.start();
        source.controller.add([_entry(bookmarkId: 1, ayahId: 5)]);
        await pumpEventQueue();
        await pumpEventQueue();

        final ready = cubit.state as BookmarksReady;
        expect(ready.entries.map((v) => v.id), [5]);
        expect(ready.bookmarkCount, isNull);
      },
    );
  });
}
