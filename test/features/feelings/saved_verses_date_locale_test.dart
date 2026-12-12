// F03 (2026-12-07 audit): the saved-verse subtitle always rendered the
// Arabic date helper, so an English screen showed an Arabic month with
// Arabic-Indic digits.
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/feelings/data/feelings_repository.dart';
import 'package:quran_yahdi/features/feelings/domain/feeling.dart';
import 'package:quran_yahdi/features/feelings/domain/saved_feeling_verse.dart';
import 'package:quran_yahdi/features/feelings/presentation/feelings_state.dart';
import 'package:quran_yahdi/features/feelings/presentation/saved_verses_cubit.dart';
import 'package:quran_yahdi/features/feelings/presentation/saved_verses_screen.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/uthmani_text_source.dart';

import '../../support/host.dart';
import '../../support/test_db.dart';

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

void main() {
  testWidgets('an English locale renders a Western-digit date', (tester) async {
    final db = newTestDb();
    final controller = StreamController<List<SavedFeelingVerse>>();
    addTearDown(controller.close);
    final cubit = SavedVersesCubit(_StreamRepo(db, controller));
    await cubit.start();
    addTearDown(cubit.close);

    controller.add([
      SavedFeelingVerse(
        id: 1,
        ayahId: 10,
        feeling: FeelingKey.qalaq,
        createdAt: DateTime(2026, 11, 26),
      ),
    ]);
    await cubit.stream.firstWhere((s) => s is SavedVersesReady);

    await pumpAppHost(
      tester,
      locale: const Locale('en'),
      home: BlocProvider<SavedVersesCubit>.value(
        value: cubit,
        child: const SavedVersesScreen(),
      ),
    );

    // November is never written in Arabic on an English screen, and no
    // Arabic-Indic digit may leak into the date.
    expect(find.textContaining('Nov'), findsOneWidget);
    for (final digit in '٠١٢٣٤٥٦٧٨٩'.split('')) {
      expect(find.textContaining(digit), findsNothing);
    }
  });
}
