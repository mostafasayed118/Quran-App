import 'package:drift/drift.dart' show Value;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/bookmark_meta.dart';
import 'package:quran_yahdi/features/quran/presentation/bookmarks/bookmark_meta_cubit.dart';
import 'package:quran_yahdi/features/quran/presentation/bookmarks/bookmarks_cubit.dart';
import 'package:quran_yahdi/features/quran/presentation/bookmarks/bookmarks_screen.dart';
import 'package:quran_yahdi/features/quran/presentation/bookmarks/bookmarks_state.dart';

import 'support/host.dart';
import 'support/test_db.dart';

class _FolderMeta implements BookmarkMetaSource {
  @override
  Future<Map<int, BookmarkMetaEntry>> load() async => {
    1: const BookmarkMetaEntry(folder: 'ورد'),
  };

  @override
  Future<void> save(Map<int, BookmarkMetaEntry> entries) async {}
}

Future<void> _seed(AppDatabase db, int bookmarks) async {
  for (var i = 1; i <= bookmarks; i++) {
    await db
        .into(db.ayahs)
        .insert(
          AyahsCompanion.insert(
            id: Value(i),
            surahId: 1,
            numberInSurah: i,
            juz: 1,
            page: 1,
            textUthmani: 'آية $i',
            textImlaei: 'آية $i',
          ),
        );
    await db.into(db.bookmarks).insert(BookmarksCompanion.insert(ayahId: i));
  }
}

Future<void> _insertAyah(AppDatabase db, int id) => db
    .into(db.ayahs)
    .insert(
      AyahsCompanion.insert(
        id: Value(id),
        surahId: 1,
        numberInSurah: id,
        juz: 1,
        page: 1,
        textUthmani: 'آية $id',
        textImlaei: 'آية $id',
      ),
    );

void main() {
  test('the repository counts every stored bookmark', () async {
    final db = newTestDb();
    expect(await AyahRepository(db).bookmarkCount(), 0);

    await _seed(db, 3);
    expect(await AyahRepository(db).bookmarkCount(), 3);
  });

  test(
    'the exact count lands in the ready state and follows a delete',
    () async {
      final db = newTestDb();
      await _seed(db, 2);
      final repo = AyahRepository(db);
      final cubit = BookmarksCubit(repo, pager: repo, count: repo);
      addTearDown(cubit.close);
      await cubit.start();

      Future<void> expectCount(int total) async {
        final now = cubit.state;
        if (now is BookmarksReady && now.bookmarkCount == total) return;
        await cubit.stream.firstWhere(
          (s) => s is BookmarksReady && s.bookmarkCount == total,
        );
      }

      await expectCount(2);

      await cubit.remove(1);
      await expectCount(1);
    },
  );

  test('the exact count follows a star toggled outside the screen', () async {
    final db = newTestDb();
    await _seed(db, 2);
    final repo = AyahRepository(db);
    final cubit = BookmarksCubit(repo, pager: repo, count: repo);
    addTearDown(cubit.close);
    await cubit.start();

    Future<void> expectCount(int total) async {
      final now = cubit.state;
      if (now is BookmarksReady && now.bookmarkCount == total) return;
      await cubit.stream.firstWhere(
        (s) => s is BookmarksReady && s.bookmarkCount == total,
      );
    }

    await expectCount(2);

    // The reader stars a new ayah while the list route stays alive beneath it.
    await _insertAyah(db, 3);
    await repo.toggleBookmark(3);
    await expectCount(3);

    // The reader unstars an existing ayah on the same live route.
    await repo.toggleBookmark(1);
    await expectCount(2);
  });

  testWidgets('the bookmarks body shows the ayah and folder counts', (
    tester,
  ) async {
    final db = newTestDb();
    await _seed(db, 2);
    final repo = AyahRepository(db);
    final cubit = BookmarksCubit(repo, pager: repo, count: repo);
    addTearDown(cubit.close);
    await cubit.start();
    final meta = BookmarkMetaCubit(source: _FolderMeta());
    addTearDown(meta.close);
    await meta.start();

    await pumpAppHost(
      tester,
      wrap: (app) => MultiBlocProvider(
        providers: [
          BlocProvider<BookmarksCubit>.value(value: cubit),
          BlocProvider<BookmarkMetaCubit>.value(value: meta),
        ],
        child: app,
      ),
      home: const BookmarksScreen(showMeta: true),
    );

    expect(find.text('آيات محفوظة: ٢ · مجلدات: ١'), findsOneWidget);
  });
}
