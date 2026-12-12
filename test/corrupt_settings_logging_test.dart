import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/settings_store.dart';
import 'package:quran_yahdi/core/domain/prayer_config.dart';
import 'package:quran_yahdi/features/library/data/hadith_position_repository.dart';
import 'package:quran_yahdi/features/prayer/data/prayer_config_repository.dart';
import 'package:quran_yahdi/features/quran/data/bookmark_meta_repository.dart';

import 'support/test_db.dart';

/// B-004: corrupt settings rows fail open to defaults, but the fallback must
/// leave an appLog diagnostic (error type only, never the payload) instead of
/// silently looking like "the user never set this". Source-scan follows the
/// repo's log-hygiene pattern (see silent_fallback_logging_test.dart).
void main() {
  const fallbacks = <String>{
    'lib/features/prayer/data/prayer_config_repository.dart',
    'lib/features/quran/data/bookmark_meta_repository.dart',
    'lib/features/library/data/hadith_position_repository.dart',
  };

  test('each corrupt-row fallback logs through appLog', () {
    for (final rel in fallbacks) {
      final file = File(rel);
      expect(file.existsSync(), isTrue, reason: '$rel missing');
      expect(
        file.readAsStringSync().contains('appLog('),
        isTrue,
        reason: '$rel swallows a corrupt row without appLog',
      );
    }
  });

  test('corrupt bookmark meta row loads empty without throwing', () async {
    final db = newTestDb();
    await SettingsStore(db).write(BookmarkMetaRepository.key, '{broken');
    await expectLater(BookmarkMetaRepository(db).load(), completion({}));
  });

  test('corrupt hadith positions row loads 0 without throwing', () async {
    final db = newTestDb();
    await SettingsStore(db).write(HadithPositionRepository.key, '{broken');
    await expectLater(
      HadithPositionRepository(db).load('pack'),
      completion(0),
    );
  });

  test('corrupt prayer config row falls back to defaults', () async {
    final db = newTestDb();
    await SettingsStore(db).write(PrayerConfig.methodKey, '{broken');
    final loaded = await PrayerConfigRepository(db).load();
    expect(loaded, PrayerConfig.egyptian);
  });
}
