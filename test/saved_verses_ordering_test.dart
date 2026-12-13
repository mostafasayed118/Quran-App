import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/domain/ayah_lookup.dart';
import 'package:quran_yahdi/features/feelings/data/feelings_repository.dart';
import 'package:quran_yahdi/features/feelings/domain/feeling.dart';
import 'package:quran_yahdi/features/feelings/domain/saved_feeling_verse.dart';
import 'package:quran_yahdi/features/feelings/presentation/feelings_state.dart';
import 'package:quran_yahdi/features/feelings/presentation/saved_verses_cubit.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/uthmani_text_source.dart';
import 'package:quran_yahdi/l10n/app_localizations.dart';

import 'support/test_db.dart';

class _EmptyUthmani implements UthmaniTextSource {
  @override
  Future<Map<int, String>> forSurah(int surahId) async => const {};

  @override
  Future<String?> forAyah(int surahId, int ayah) async => null;
}

class _StreamRepo extends FeelingsRepository {
  _StreamRepo(AppDatabase db, this.controller)
    : super(db, _EmptyUthmani(), AyahRepository(db));

  final StreamController<List<SavedFeelingVerse>> controller;

  @override
  Stream<List<SavedFeelingVerse>> watchSaved() => controller.stream;
}

Ayah _ayah(int id, int surah, int number) => Ayah(
  id: id,
  surahId: surah,
  numberInSurah: number,
  juz: 1,
  page: 1,
  textUthmani: 'نص',
  textImlaei: 'نص',
  sajda: false,
);

class _Lookup implements AyahLookup {
  _Lookup(this.rows, {this.throws = false});

  final Map<int, Ayah> rows;
  final bool throws;

  @override
  Future<Ayah?> ayahById(int ayahId) async {
    if (throws) throw StateError('lookup gone');
    return rows[ayahId];
  }

  @override
  Future<Surah?> surahById(int surahId) async => null;

  @override
  Future<List<Ayah>> ayahsForRange(int s, int f, int t) async => const [];
}

SavedFeelingVerse _saved(int id, int ayahId) => SavedFeelingVerse(
  id: id,
  ayahId: ayahId,
  feeling: FeelingKey.qalaq,
  createdAt: DateTime(2026, 3, id),
);

void main() {
  test(
    'mushaf sort puts resolved rows first in order, unresolved last stable',
    () async {
      final db = newTestDb();
      final controller = StreamController<List<SavedFeelingVerse>>();
      addTearDown(controller.close);
      final cubit = SavedVersesCubit(
        _StreamRepo(db, controller),
        lookup: _Lookup({
          30: _ayah(30, 2, 1),
          10: _ayah(10, 2, 1),
          20: _ayah(20, 1, 5),
        }),
      );
      addTearDown(cubit.close);
      await cubit.start();

      controller.add([
        _saved(1, 30),
        _saved(2, 99),
        _saved(3, 10),
        _saved(4, 98),
        _saved(5, 20),
      ]);
      await cubit.stream.firstWhere((s) => s is SavedVersesReady);
      cubit.setSort(SavedVersesSort.mushaf);

      final loc = await AppLocalizations.delegate.load(const Locale('ar'));
      final rows = cubit.visibleRows(loc);
      expect(rows.map((r) => r.verse.id).toList(), [5, 1, 3, 2, 4]);
      expect(rows.last.ref, isNull);
    },
  );

  test('a failing ref lookup still emits ready rows without refs', () async {
    final db = newTestDb();
    final controller = StreamController<List<SavedFeelingVerse>>();
    addTearDown(controller.close);
    final cubit = SavedVersesCubit(
      _StreamRepo(db, controller),
      lookup: _Lookup(const {}, throws: true),
    );
    addTearDown(cubit.close);
    await cubit.start();

    controller.add([_saved(1, 30)]);
    final ready =
        await cubit.stream.firstWhere((s) => s is SavedVersesReady)
            as SavedVersesReady;
    expect(ready.verses.map((v) => v.id), [1]);
    expect(ready.refs, isEmpty);
  });
}
