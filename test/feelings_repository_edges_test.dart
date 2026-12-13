import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/feelings/data/feelings_repository.dart';
import 'package:quran_yahdi/features/feelings/domain/feeling.dart';
import 'package:quran_yahdi/features/quran/data/ayah_repository.dart';
import 'package:quran_yahdi/features/quran/data/uthmani_text_source.dart';

import 'support/test_db.dart';

class _StubUthmani implements UthmaniTextSource {
  @override
  Future<Map<int, String>> forSurah(int surahId) async => const {};

  @override
  Future<String?> forAyah(int surahId, int ayah) async => 'نص الآية';
}

void main() {
  test(
    'load names the missing ayah instead of returning a blank view',
    () async {
      final db = newTestDb();
      final repo = FeelingsRepository(db, _StubUthmani(), AyahRepository(db));

      await expectLater(
        repo.load(
          FeelingKey.qalaq,
          const FeelingVerse(surah: 13, ayah: 28, excerpt: 'x'),
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('13:28'),
          ),
        ),
      );
    },
  );

  test(
    'watchSaved maps rows newest first, unknown feeling falls back',
    () async {
      final db = newTestDb();
      await db
          .into(db.feelingSavedVerses)
          .insert(
            FeelingSavedVersesCompanion.insert(
              id: const Value(1),
              ayahId: 10,
              feeling: 'huzn',
              createdAt: Value(DateTime(2026, 1, 1)),
            ),
          );
      await db
          .into(db.feelingSavedVerses)
          .insert(
            FeelingSavedVersesCompanion.insert(
              id: const Value(2),
              ayahId: 20,
              feeling: 'not-a-feeling',
              createdAt: Value(DateTime(2026, 1, 2)),
            ),
          );
      final repo = FeelingsRepository(db, _StubUthmani(), AyahRepository(db));

      final saved = await repo.watchSaved().first;

      expect(saved.map((v) => v.id), [2, 1]);
      expect(saved.first.feeling, FeelingKey.qalaq);
      expect(saved.last.feeling, FeelingKey.huzn);
      expect(saved.first.ayahId, 20);
    },
  );
}
