import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/feelings/data/feelings_repository.dart';
import 'package:quran_yahdi/features/feelings/domain/feeling.dart';
import 'package:quran_yahdi/features/feelings/domain/saved_feeling_verse.dart';
import 'package:quran_yahdi/features/feelings/presentation/feelings_cubit.dart';
import 'package:quran_yahdi/features/feelings/presentation/feelings_state.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/uthmani_text_source.dart';

class _StubUthmani implements UthmaniTextSource {
  @override
  Future<Map<int, String>> forSurah(int surahId) async => {};

  @override
  Future<String?> forAyah(int surahId, int ayah) async =>
      (await forSurah(surahId))[ayah];
}

/// Repo double whose load/save/delete/watch can be gated or made to fail.
class _SpyRepo extends FeelingsRepository {
  _SpyRepo(AppDatabase db) : super(db, _StubUthmani(), AyahRepository(db));

  Completer<void>? loadGate;
  bool saveThrows = false;
  bool deleteThrows = false;
  final watch = StreamController<List<SavedFeelingVerse>>.broadcast();

  static FeelingVerseView view(FeelingKey feeling) => FeelingVerseView(
    feeling: feeling,
    verse: FeelingsCatalog.byKey(feeling)!.verses.first,
    fullText: 'آية',
    surahName: 'الرعد',
    juz: 13,
    ayahId: 1,
  );

  @override
  Future<FeelingVerseView> load(FeelingKey feeling, FeelingVerse verse) async {
    final gate = loadGate;
    if (gate != null) await gate.future;
    return view(feeling);
  }

  @override
  Future<List<FeelingVerseView>> forFeeling(FeelingKey key) async {
    final gate = loadGate;
    if (gate != null) await gate.future;
    return [view(key)];
  }

  @override
  Future<bool> isSaved(int ayahId) async => false;

  @override
  Future<void> save(int ayahId, FeelingKey feeling) async {
    if (saveThrows) throw StateError('db down');
  }

  @override
  Future<void> delete(int id) async {
    if (deleteThrows) throw StateError('db down');
  }

  @override
  Stream<List<SavedFeelingVerse>> watchSaved() => watch.stream;
}

void main() {
  late AppDatabase db;
  late _SpyRepo repo;

  setUp(() {
    db = AppDatabase.test(NativeDatabase.memory());
    repo = _SpyRepo(db);
  });

  tearDown(() async {
    await repo.watch.close();
    await db.close();
  });

  test('verse detail: closing mid-load does not throw on completion', () async {
    final verse = FeelingsCatalog.byKey(FeelingKey.qalaq)!.verses.first;
    final cubit = VerseDetailCubit(
      repo,
      FeelingKey.qalaq,
      verse.surah,
      verse.ayah,
    );
    repo.loadGate = Completer<void>();
    final started = cubit.start();
    await cubit.close();
    repo.loadGate!.complete();
    await expectLater(started, completes);
  });

  test(
    'feeling verses: closing mid-load does not throw on completion',
    () async {
      final cubit = FeelingVersesCubit(repo, FeelingKey.qalaq);
      repo.loadGate = Completer<void>();
      final started = cubit.start();
      await cubit.close();
      repo.loadGate!.complete();
      await expectLater(started, completes);
    },
  );

  test(
    'verse detail: a failed save reports false and keeps the state',
    () async {
      final verse = FeelingsCatalog.byKey(FeelingKey.qalaq)!.verses.first;
      final cubit = VerseDetailCubit(
        repo,
        FeelingKey.qalaq,
        verse.surah,
        verse.ayah,
      );
      addTearDown(cubit.close);
      await cubit.start();
      repo.saveThrows = true;

      expect(await cubit.toggleSave(), isFalse);
      final state = cubit.state as VerseDetailReady;
      expect(state.isSaved, isFalse);
    },
  );

  test('feelings: a watch error after Ready surfaces Failed', () async {
    final cubit = FeelingsCubit(repo);
    addTearDown(cubit.close);
    final started = cubit.start();
    repo.watch.add(const []);
    await started;
    expect(cubit.state, isA<FeelingsReady>());

    repo.watch.addError(StateError('db down'));
    await pumpEventQueue();
    expect(cubit.state, isA<FeelingsFailed>());
  });

  test('saved verses: delete reports failure instead of throwing', () async {
    final cubit = SavedVersesCubit(repo);
    addTearDown(cubit.close);
    repo.deleteThrows = true;
    expect(await cubit.delete(7), isFalse);
    repo.deleteThrows = false;
    expect(await cubit.delete(7), isTrue);
  });
}
