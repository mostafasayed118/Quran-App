import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/tracker/data/khatma_repository.dart';
import 'package:quran_yahdi/features/tracker/data/prayer_log_repository.dart';
import 'package:quran_yahdi/features/tracker/presentation/tracker_cubit.dart';
import 'package:quran_yahdi/features/tracker/presentation/tracker_state.dart';

import 'support/test_db.dart';

class _FakeKhatma extends KhatmaRepository {
  _FakeKhatma(super.db);

  Object? planError;
  Object? startError;
  Object? resetError;
  KhatmaPlan? plan;
  ({int page, int surahId, int numberInSurah})? anchor;
  int? firstAyahId;
  int advancedTo = -1;
  bool completed = false;

  @override
  Future<KhatmaPlan?> currentPlan() async {
    final e = planError;
    if (e != null) throw e;
    return plan;
  }

  @override
  Future<({int page, int surahId, int numberInSurah})?> anchorFor(
    int ayahId,
  ) async => anchor;

  @override
  Future<void> startPlan(int targetPages) async {
    final e = startError;
    if (e != null) throw e;
  }

  @override
  Future<void> reset() async {
    final e = resetError;
    if (e != null) throw e;
  }

  @override
  Future<int?> firstAyahIdOfPage(int page) async => firstAyahId;

  @override
  Future<void> advanceTo(int ayahId) async => advancedTo = ayahId;

  @override
  Future<void> complete() async => completed = true;
}

void main() {
  late AppDatabase db;
  late _FakeKhatma khatma;

  setUp(() {
    db = newTestDb();
    khatma = _FakeKhatma(db);
  });

  Future<TrackerCubit> build() async {
    final cubit = TrackerCubit(
      repo: PrayerLogRepository(db),
      khatma: khatma,
      clock: () => DateTime(2026, 6, 1),
    );
    addTearDown(cubit.close);
    await cubit.start();
    await cubit.loaded;
    return cubit;
  }

  bool actionFailed(TrackerCubit cubit) =>
      (cubit.state as TrackerReady).actionFailed;

  test(
    'a khatma read failure hides the card, prayer log still loads',
    () async {
      khatma.planError = StateError('db locked');
      final cubit = await build();

      final ready = cubit.state as TrackerReady;
      expect(ready.khatmaAvailable, isFalse);
      expect(ready.khatma, isNull);
      expect(actionFailed(cubit), isFalse);
    },
  );

  test('a start failure flags the action instead of throwing', () async {
    khatma.startError = StateError('db locked');
    final cubit = await build();

    await cubit.startKhatma(30);
    expect(actionFailed(cubit), isTrue);
  });

  test('advance without a plan flags the action', () async {
    khatma.plan = null;
    final cubit = await build();

    await cubit.finishWirdToday();
    expect(actionFailed(cubit), isTrue);
    expect(khatma.advancedTo, -1);
  });

  test('advance without an anchor flags the action', () async {
    khatma.plan = KhatmaPlan(
      ayahId: 8,
      targetPages: 30,
      updatedAt: DateTime(2026, 6, 1),
    );
    khatma.anchor = null;
    final cubit = await build();

    await cubit.finishWirdToday();
    expect(actionFailed(cubit), isTrue);
    expect(khatma.advancedTo, -1);
  });

  test('advance to a page with no ayah flags the action', () async {
    khatma.plan = KhatmaPlan(
      ayahId: 8,
      targetPages: 604,
      updatedAt: DateTime(2026, 6, 1),
    );
    khatma.anchor = (page: 1, surahId: 1, numberInSurah: 1);
    khatma.firstAyahId = null;
    final cubit = await build();

    await cubit.finishWirdToday();
    expect(actionFailed(cubit), isTrue);
    expect(khatma.completed, isFalse);
  });

  test('a failing advance read flags the action', () async {
    final cubit = await build();
    khatma.planError = StateError('plan gone mid-flight');

    await cubit.finishWirdToday();
    expect(actionFailed(cubit), isTrue);
  });

  test('a reset failure flags the action instead of throwing', () async {
    khatma.resetError = StateError('db locked');
    final cubit = await build();

    await cubit.resetKhatma();
    expect(actionFailed(cubit), isTrue);
  });
}
