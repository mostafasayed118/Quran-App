import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/features/backup/data/backup_codec.dart';
import 'package:quran_yahdi/features/backup/data/backup_inventory.dart';
import 'package:quran_yahdi/features/backup/data/backup_merger.dart';
import 'package:quran_yahdi/features/backup/domain/backup_models.dart';

void main() {
  group('BackupSummary.isEmpty', () {
    test('a feelings-only delta is not empty (merge stays enabled)', () {
      const summary = BackupSummary(
        newBookmarks: 0,
        mergedPrayerDays: 0,
        planReplaced: false,
        tasbihCountDelta: 0,
        tasbihChanged: false,
        lastReadChanged: false,
        settingsKeysApplied: 0,
        newSavedFeelingVerses: 2,
      );
      expect(summary.isEmpty, isFalse);
    });
  });

  group('hadith positions merge', () {
    test('per-pack max merge keeps local packs absent from the import', () {
      final merged = mergeSettings(
        existing: const {backupKeyHadithPositions: '{"a":5}'},
        imported: const {backupKeyHadithPositions: '{"a":2,"b":9}'},
      );
      final written = merged.toWrite[backupKeyHadithPositions];
      expect(written, isNotNull);
      expect(jsonDecode(written!), {'a': 5, 'b': 9});
    });

    test('invalid imported JSON is skipped, never stored verbatim', () {
      final merged = mergeSettings(
        existing: const {backupKeyHadithPositions: '{"a":5}'},
        imported: const {backupKeyHadithPositions: 'not json'},
      );
      expect(merged.toWrite, isNot(contains(backupKeyHadithPositions)));
      expect(
        merged.skippedDocuments,
        contains(backupKeyHadithPositions),
      );
    });
  });

  group('codec hardening', () {
    test('negative tasbih count/target never survive decode', () {
      const raw =
          '{"app":"$kBackupAppId","format":$kBackupFormat,'
          '"data":{"bookmarks":[],"lastRead":null,"khatma":[],'
          '"prayerLog":[],"tasbih":{"count":-5,"target":-3},"settings":{}}}';
      final decoded = decode(raw);
      expect(decoded, isA<BackupDecodeSuccess>());
      final tasbih =
          (decoded as BackupDecodeSuccess).document.data.tasbih;
      expect(tasbih, isNotNull);
      expect(tasbih!.count, greaterThanOrEqualTo(0));
      expect(tasbih.target, greaterThanOrEqualTo(0));
    });
  });
}
