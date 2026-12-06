import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/feelings/data/feelings_repository.dart';
import 'package:quran_yahdi/features/feelings/domain/feeling.dart';
import 'package:quran_yahdi/features/feelings/domain/saved_feeling_verse.dart';
import 'package:quran_yahdi/features/feelings/presentation/feelings_cubit.dart';
import 'package:quran_yahdi/features/feelings/presentation/feelings_state.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/uthmani_text_source.dart';

import 'support/test_db.dart';

/// The feelings hub promises a live saved count (Q43). A save from the verse
/// detail screen must move the count without re-entering the route.

class _EmptyUthmani implements UthmaniTextSource {
  @override
  Future<Map<int, String>> forSurah(int surahId) async => const {};

  @override
  Future<String?> forAyah(int surahId, int ayah) async => null;
}

class _StreamRepo extends FeelingsRepository {
  _StreamRepo(AppDatabase db) : super(db, _EmptyUthmani(), AyahRepository(db));

  int watchCalls = 0;
  final controller = StreamController<List<SavedFeelingVerse>>.broadcast();

  @override
  Stream<List<SavedFeelingVerse>> watchSaved() {
    watchCalls++;
    return controller.stream;
  }
}

SavedFeelingVerse _row(int id) => SavedFeelingVerse(
  id: id,
  ayahId: id,
  feeling: FeelingKey.qalaq,
  createdAt: DateTime(2026, 12, 6),
);

void main() {
  test('the hub saved count follows the live saved stream', () async {
    final repo = _StreamRepo(newTestDb());
    addTearDown(repo.controller.close);
    final cubit = FeelingsCubit(repo);
    addTearDown(cubit.close);

    final started = cubit.start();
    await pumpEventQueue();
    repo.controller.add([_row(1), _row(2)]);
    await pumpEventQueue();

    expect(cubit.state, isA<FeelingsReady>());
    expect((cubit.state as FeelingsReady).savedVerseCount, 2);

    repo.controller.add([_row(1), _row(2), _row(3)]);
    await pumpEventQueue();

    expect((cubit.state as FeelingsReady).savedVerseCount, 3);
    await started;
  });

  test('a failed watch emits failed and a retry can recover', () async {
    final repo = _StreamRepo(newTestDb());
    addTearDown(repo.controller.close);
    final cubit = FeelingsCubit(repo);
    addTearDown(cubit.close);

    final started = cubit.start();
    await pumpEventQueue();
    repo.controller.addError(StateError('watch failed'));
    await pumpEventQueue();

    expect(cubit.state, isA<FeelingsFailed>());
    await started;

    final retried = cubit.start();
    await pumpEventQueue();
    repo.controller.add([_row(7)]);
    await pumpEventQueue();

    expect(cubit.state, isA<FeelingsReady>());
    expect((cubit.state as FeelingsReady).savedVerseCount, 1);
    await retried;
  });
}
