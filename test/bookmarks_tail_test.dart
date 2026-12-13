import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/quran/data/ayah_source.dart';
import 'package:quran_yahdi/features/quran/data/bookmark_pager.dart';
import 'package:quran_yahdi/features/quran/presentation/bookmarks/bookmarks_cubit.dart';
import 'package:quran_yahdi/features/quran/presentation/bookmarks/bookmarks_screen.dart';

import 'support/host.dart';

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

class _ScriptedPager implements BookmarkPager {
  final controller = StreamController<BookmarkPage>.broadcast();
  int pageTwoCalls = 0;

  @override
  Stream<BookmarkPage> watchFirstPage({int limit = kBookmarkPageSize}) =>
      controller.stream;

  @override
  Future<BookmarkPage> entriesBefore(
    int b, {
    int limit = kBookmarkPageSize,
  }) async {
    pageTwoCalls++;
    if (pageTwoCalls == 1) throw StateError('page read failed');
    return BookmarkPage(
      entries: [_entry(bookmarkId: 0, ayahId: 99)],
      hasMore: false,
    );
  }
}

void main() {
  Future<void> pumpScreen(WidgetTester tester, BookmarksCubit cubit) async {
    await pumpAppHost(
      tester,
      settle: false,
      home: BlocProvider<BookmarksCubit>.value(
        value: cubit,
        child: const BookmarksScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('scrolling into a failed page offers retry, then appends', (
    tester,
  ) async {
    final pager = _ScriptedPager();
    addTearDown(pager.controller.close);
    final cubit = BookmarksCubit(_FakeAyahSource(), pager: pager);
    addTearDown(cubit.close);
    await cubit.start();
    pager.controller.add(
      BookmarkPage(
        entries: [_entry(bookmarkId: 2, ayahId: 7)],
        hasMore: true,
      ),
    );
    await pumpScreen(tester, cubit);
    expect(find.text('text 7'), findsOneWidget);

    // Scrolling near the end asks for the next page, which fails once.
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('أعِد المحاولة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('text 99'), findsOneWidget);
  });

  testWidgets('a failed load renders the error pane with its retry', (
    tester,
  ) async {
    final source = _FakeAyahSource();
    addTearDown(source.controller.close);
    final cubit = BookmarksCubit(source);
    addTearDown(cubit.close);
    await cubit.start();
    await pumpScreen(tester, cubit);

    source.controller.addError(StateError('db gone'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('أعِد المحاولة'), findsOneWidget);
  });
}
