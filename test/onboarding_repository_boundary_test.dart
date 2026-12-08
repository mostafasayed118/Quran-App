import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/settings_store.dart';
import 'package:quran_yahdi/features/onboarding/data/onboarding_repository.dart';

import 'support/test_db.dart';

// P-021 boundary pinning for the onboarding flag store: only the exact
// persisted value counts as completed.

void main() {
  test('a fresh install has not completed the flow', () async {
    final db = newTestDb();
    addTearDown(db.close);
    final repo = OnboardingRepository(db);

    expect(await repo.isCompleted(), isFalse);
  });

  test('markCompleted is idempotent and persists the exact value', () async {
    final db = newTestDb();
    addTearDown(db.close);
    final repo = OnboardingRepository(db);
    final settings = SettingsStore(db);

    await repo.markCompleted();
    await repo.markCompleted();

    expect(await repo.isCompleted(), isTrue);
    expect(await settings.read(OnboardingRepository.completedKey), 'true');
  });

  test('only the exact stored value counts as completed', () async {
    final db = newTestDb();
    addTearDown(db.close);
    final repo = OnboardingRepository(db);
    final settings = SettingsStore(db);

    for (final value in ['TRUE', 'True', '1', ' true', 'true ', 'yes', '']) {
      await settings.write(OnboardingRepository.completedKey, value);
      expect(
        await repo.isCompleted(),
        isFalse,
        reason: 'stored value "$value" must not count as completed',
      );
    }
  });
}
