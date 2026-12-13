import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/domain/ayah_batch_lookup.dart';
import 'package:quran_yahdi/features/feelings/data/feelings_repository.dart';
import 'package:quran_yahdi/features/feelings/domain/feeling.dart';
import 'package:quran_yahdi/features/feelings/domain/saved_feeling_verse.dart';
import 'package:quran_yahdi/features/feelings/presentation/feelings_state.dart';
import 'package:quran_yahdi/features/feelings/presentation/saved_verses_cubit.dart';
import 'package:quran_yahdi/features/feelings/presentation/saved_verses_screen.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/uthmani_text_source.dart';
import 'package:quran_yahdi/l10n/app_localizations.dart';

import 'support/host.dart';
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

/// 13:28, 65:2 and 2:1 — deliberately not emitted in mushaf order.
const _resolved = <int, (int, int, String)>{
  10: (13, 28, 'ٱلرَّحْمَٰنُ ٱلرَّحِيمِ'),
  20: (65, 2, 'ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ'),
  30: (2, 1, 'الٓمٓ'),
};

class _Batch implements AyahBatchLookup {
  @override
  Future<List<Ayah>> ayahsByIds(List<int> ids) async => [
    for (final id in ids)
      if (_resolved.containsKey(id))
        Ayah(
          id: id,
          surahId: _resolved[id]!.$1,
          numberInSurah: _resolved[id]!.$2,
          juz: 1,
          page: 1,
          textUthmani: _resolved[id]!.$3,
          textImlaei: _resolved[id]!.$3,
          sajda: false,
        ),
  ];
}

SavedFeelingVerse _saved(int id, int ayahId, FeelingKey feeling, DateTime at) =>
    SavedFeelingVerse(id: id, ayahId: ayahId, feeling: feeling, createdAt: at);

void main() {
  late AppDatabase db;
  late StreamController<List<SavedFeelingVerse>> controller;

  setUp(() {
    db = newTestDb();
    controller = StreamController<List<SavedFeelingVerse>>();
    // Emission order is newest first: 13:28 (newest), 65:2, 2:1.
    controller.add([
      _saved(1, 10, FeelingKey.qalaq, DateTime(2026, 3, 3)),
      _saved(2, 20, FeelingKey.huzn, DateTime(2026, 3, 2)),
      _saved(3, 30, FeelingKey.qalaq, DateTime(2026, 3, 1)),
    ]);
  });

  tearDown(() => controller.close());

  Future<void> pumpScreen(WidgetTester tester) async {
    final cubit = SavedVersesCubit(
      _StreamRepo(db, controller),
      batch: _Batch(),
    );
    addTearDown(cubit.close);
    await cubit.start();
    await cubit.stream.firstWhere((s) => s is SavedVersesReady);
    await pumpAppHost(
      tester,
      wrap: (app) =>
          BlocProvider<SavedVersesCubit>.value(value: cubit, child: app),
      home: const SavedVersesScreen(),
    );
  }

  Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 10),
  );

  testWidgets('search matches feeling, Uthmani text and either digit set', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.enterText(find.byType(TextField), 'قلق');
    await settle(tester);
    expect(find.text('قلق · ١٣:٢٨'), findsOneWidget);
    expect(find.text('قلق · ٢:١'), findsOneWidget);
    expect(find.text('حزن · ٦٥:٢'), findsNothing);

    // Diacritics in the stored Uthmani text must not defeat the query.
    await tester.enterText(find.byType(TextField), 'الرحمن');
    await settle(tester);
    expect(find.text('قلق · ١٣:٢٨'), findsOneWidget);
    expect(find.text('قلق · ٢:١'), findsNothing);

    // A query typed in Arabic-Indic digits finds the Western label.
    await tester.enterText(find.byType(TextField), '٦٥');
    await settle(tester);
    expect(find.text('حزن · ٦٥:٢'), findsOneWidget);
    expect(find.text('قلق · ١٣:٢٨'), findsNothing);
  });

  testWidgets('a query with no match shows the localized empty result', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.enterText(find.byType(TextField), 'ززز');
    await settle(tester);

    expect(find.text('لا نتائج مطابقة'), findsOneWidget);
  });

  testWidgets('mushaf sort reorders the list and newest restores it', (
    tester,
  ) async {
    await pumpScreen(tester);

    double top(String label) => tester.getTopLeft(find.text(label)).dy;

    expect(top('قلق · ١٣:٢٨'), lessThan(top('قلق · ٢:١')));

    await tester.tap(find.byIcon(Icons.sort));
    await settle(tester);
    await tester.tap(find.text('ترتيب المصحف'));
    await settle(tester);

    expect(top('قلق · ٢:١'), lessThan(top('قلق · ١٣:٢٨')));
    expect(top('قلق · ١٣:٢٨'), lessThan(top('حزن · ٦٥:٢')));

    await tester.tap(find.byIcon(Icons.sort));
    await settle(tester);
    await tester.tap(find.text('الأحدث أولًا'));
    await settle(tester);

    expect(top('قلق · ١٣:٢٨'), lessThan(top('قلق · ٢:١')));
  });

  test('the cubit owns the match and mushaf order rules', () async {
    final cubit = SavedVersesCubit(
      _StreamRepo(db, controller),
      batch: _Batch(),
    );
    addTearDown(cubit.close);
    await cubit.start();
    await cubit.stream.firstWhere((s) => s is SavedVersesReady);
    final loc = lookupAppLocalizations(const Locale('ar'));

    List<int> surahs() => [
      for (final row in cubit.visibleRows(loc)) row.ref!.surahId,
    ];

    // Newest first by default.
    expect(surahs(), [13, 65, 2]);

    cubit.setQuery('قلق');
    expect(
      [for (final row in cubit.visibleRows(loc)) row.verse.ayahId],
      [10, 30],
    );

    // Diacritics in the stored Uthmani text must not defeat the query.
    cubit.setQuery('الرحمن');
    expect([for (final row in cubit.visibleRows(loc)) row.verse.ayahId], [10]);

    cubit.setQuery('');
    cubit.setSort(SavedVersesSort.mushaf);
    expect(surahs(), [2, 13, 65]);
  });
}
