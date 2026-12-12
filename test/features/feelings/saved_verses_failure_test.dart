// F01 (2026-12-07 audit): the saved-verses watch could fail and the screen
// stayed on a spinner forever (no failed arm, unguarded `as Ready` cast).
// A failed watch must surface a localized error with retry, and retry must
// resubscribe instead of staying dead.
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/widgets/loading_and_error_views.dart';
import 'package:quran_yahdi/features/feelings/data/feelings_repository.dart';
import 'package:quran_yahdi/features/feelings/domain/saved_feeling_verse.dart';
import 'package:quran_yahdi/features/feelings/presentation/feelings_state.dart';
import 'package:quran_yahdi/features/feelings/presentation/saved_verses_cubit.dart';
import 'package:quran_yahdi/features/feelings/presentation/saved_verses_screen.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/uthmani_text_source.dart';
import 'package:quran_yahdi/l10n/app_localizations.dart';

import '../../support/host.dart';
import '../../support/test_db.dart';

class _EmptyUthmani implements UthmaniTextSource {
  @override
  Future<Map<int, String>> forSurah(int surahId) async => const {};

  @override
  Future<String?> forAyah(int surahId, int ayah) async => null;
}

/// First watch fails, every later watch emits an empty saved list.
class _FlakyRepo extends FeelingsRepository {
  _FlakyRepo(AppDatabase db) : super(db, _EmptyUthmani(), AyahRepository(db));

  int watchCalls = 0;

  @override
  Stream<List<SavedFeelingVerse>> watchSaved() {
    watchCalls++;
    if (watchCalls == 1) {
      return Stream<List<SavedFeelingVerse>>.error(StateError('boom'));
    }
    return Stream<List<SavedFeelingVerse>>.value(const <SavedFeelingVerse>[]);
  }
}

void main() {
  test(
    'a failing watch emits failed and retry resubscribes to ready',
    () async {
      final repo = _FlakyRepo(newTestDb());
      final cubit = SavedVersesCubit(repo);
      addTearDown(cubit.close);

      await cubit.start();
      await pumpEventQueue();
      expect(cubit.state, isA<SavedVersesFailed>());

      await cubit.retry();
      await pumpEventQueue();
      expect(repo.watchCalls, 2);
      expect(cubit.state, isA<SavedVersesReady>());
    },
  );

  testWidgets('the screen renders the error view with retry on failure', (
    tester,
  ) async {
    final repo = _FlakyRepo(newTestDb());
    final cubit = SavedVersesCubit(repo);
    addTearDown(cubit.close);

    await pumpAppHost(
      tester,
      home: BlocProvider<SavedVersesCubit>.value(
        value: cubit,
        child: const SavedVersesScreen(),
      ),
      settle: false,
    );

    await cubit.start();
    await tester.pump();
    await tester.pump();

    final loc = AppLocalizations.of(
      tester.element(find.byType(SavedVersesScreen)),
    );
    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text(loc.genericError), findsOneWidget);
    expect(find.text(loc.retry), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
