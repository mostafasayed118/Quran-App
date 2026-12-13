import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/db/settings_store.dart';
import 'package:quran_yahdi/features/feelings/data/feelings_repository.dart';
import 'package:quran_yahdi/features/feelings/domain/saved_feeling_verse.dart';
import 'package:quran_yahdi/features/feelings/presentation/feelings_cubit.dart';
import 'package:quran_yahdi/features/feelings/presentation/feelings_state.dart';
import 'package:quran_yahdi/features/prayer/data/city_repository.dart';
import 'package:quran_yahdi/features/qibla/presentation/qibla_screen.dart';
import 'package:quran_yahdi/features/qibla/presentation/qibla_state.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/juz_index_source.dart';
import 'package:quran_yahdi/features/quran/data/uthmani_text_source.dart';
import 'package:quran_yahdi/features/quran/domain/juz_summary.dart';
import 'package:quran_yahdi/features/quran/presentation/index/juz_index_cubit.dart';
import 'package:quran_yahdi/features/quran/presentation/index/juz_index_state.dart';

import 'support/test_db.dart';

class _JuzSource implements JuzIndexSource {
  _JuzSource(this.stream);

  final Stream<List<JuzSummary>> stream;

  @override
  Stream<List<JuzSummary>> watchJuz() => stream;
}

class _ThrowingJuzSource implements JuzIndexSource {
  @override
  Stream<List<JuzSummary>> watchJuz() => throw StateError('index unreadable');
}

class _EmptyUthmani implements UthmaniTextSource {
  @override
  Future<Map<int, String>> forSurah(int surahId) async => const {};

  @override
  Future<String?> forAyah(int surahId, int ayah) async => null;
}

class _CloseableFeelingsRepo extends FeelingsRepository {
  _CloseableFeelingsRepo(AppDatabase db)
    : super(db, _EmptyUthmani(), AyahRepository(db));

  final controller = StreamController<List<SavedFeelingVerse>>();

  @override
  Stream<List<SavedFeelingVerse>> watchSaved() => controller.stream;
}

void main() {
  group('qiblaBodyShouldRebuild', () {
    test('a repeated failure does not rebuild the body', () {
      expect(
        qiblaBodyShouldRebuild(
          const QiblaState.failed(),
          const QiblaState.failed(),
        ),
        isFalse,
      );
    });

    test('a repeated loading state does not rebuild the body', () {
      expect(
        qiblaBodyShouldRebuild(
          const QiblaState.loading(),
          const QiblaState.loading(),
        ),
        isFalse,
      );
    });
  });

  group('JuzIndexCubit failures', () {
    test('a stream error emits the failed state', () async {
      final controller = StreamController<List<JuzSummary>>.broadcast();
      addTearDown(controller.close);
      final cubit = JuzIndexCubit(source: _JuzSource(controller.stream));
      addTearDown(cubit.close);
      await cubit.start();

      controller.addError(StateError('stream broke'));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state, isA<JuzIndexFailed>());
    });

    test('a source that throws on listen emits the failed state', () async {
      final cubit = JuzIndexCubit(source: _ThrowingJuzSource());
      addTearDown(cubit.close);

      await cubit.start();

      expect(cubit.state, isA<JuzIndexFailed>());
    });
  });

  test('FeelingsCubit fails when the saved stream closes first', () async {
    final repo = _CloseableFeelingsRepo(newTestDb());
    addTearDown(repo.controller.close);
    final cubit = FeelingsCubit(repo);
    addTearDown(cubit.close);

    final started = cubit.start();
    await repo.controller.close();
    await started;

    expect(cubit.state, isA<FeelingsFailed>());
  });

  group('CityRepository edges', () {
    test('nearestTo throws when the catalog is empty', () async {
      final repo = CityRepository(db: newTestDb(), loader: () async => []);
      await expectLater(repo.nearestTo(30, 31), throwsStateError);
    });

    test(
      'selectedCity resolves an id-only stored city from the catalog',
      () async {
        final db = newTestDb();
        await SettingsStore(db).write(selectedCityKey, '{"id":"cairo"}');
        final repo = CityRepository(
          db: db,
          loader: () async => [
            <String, dynamic>{
              'id': 'cairo',
              'nameAr': 'القاهرة',
              'nameEn': 'Cairo',
              'lat': 30.0444,
              'lng': 31.2357,
            },
          ],
        );

        final city = await repo.selectedCity();

        expect(city, isNotNull);
        expect(city!.id, 'cairo');
        expect(city.lat, closeTo(30.0444, 0.0001));
      },
    );

    test('selectedCity returns null for an empty stored id', () async {
      final db = newTestDb();
      await SettingsStore(db).write(selectedCityKey, '{"id":""}');
      final repo = CityRepository(
        db: db,
        loader: () async => [
          <String, dynamic>{
            'id': 'cairo',
            'nameAr': 'القاهرة',
            'nameEn': 'Cairo',
            'lat': 30.0444,
            'lng': 31.2357,
          },
        ],
      );

      expect(await repo.selectedCity(), isNull);
    });
  });
}
