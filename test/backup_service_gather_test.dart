import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/backup/data/backup_codec.dart';
import 'package:quran_yahdi/features/backup/data/backup_crypto.dart';
import 'package:quran_yahdi/features/backup/data/backup_service.dart';

import 'support/test_db.dart';

void main() {
  test('encryptForExport wraps with a passphrase and decodes back', () async {
    final db = newTestDb();
    final service = BackupService(db: db, reschedule: () async {});
    final raw = encode(
      BackupDocument(
        exportedAt: DateTime.utc(2026, 10, 22),
        schemaVersion: 2,
        data: const BackupData(
          bookmarks: [],
          lastReadAyahId: 12,
          khatma: [],
          prayerLog: [],
          tasbih: null,
          settings: {'wird_enabled': 'true'},
        ),
      ),
    );

    final envelope = await service.encryptForExport(raw, 'passphrase');

    expect(isEncryptedBackupEnvelope(envelope), isTrue);
    final result = await service.decodeImport(
      Uint8List.fromList(utf8.encode(envelope)),
      passphrase: 'passphrase',
    );
    expect(result, isA<BackupDecodeSuccess>());
    final success = result as BackupDecodeSuccess;
    expect(success.document.data.lastReadAyahId, 12);
    expect(success.document.data.settings['wird_enabled'], 'true');
  });

  test('export gathers every row across the page boundary', () async {
    final db = newTestDb();
    final service = BackupService(db: db, reschedule: () async {});
    final created = DateTime(2026, 1, 1);
    final firstDay = DateTime(2020, 1, 1);

    // One row past the 500-row gather page in each unbounded table: the
    // second page must be read, not dropped.
    await db.batch((batch) {
      for (var i = 1; i <= 501; i++) {
        batch.insert(
          db.bookmarks,
          BookmarksCompanion.insert(
            ayahId: i,
            createdAt: Value(created.add(Duration(minutes: i))),
          ),
        );
        batch.insert(
          db.feelingSavedVerses,
          FeelingSavedVersesCompanion.insert(
            ayahId: i,
            feeling: 'amal',
            createdAt: Value(created.add(Duration(minutes: i))),
          ),
        );
        batch.insert(
          db.prayerLog,
          PrayerLogCompanion.insert(
            day: firstDay.add(Duration(days: i)),
            fajr: const Value(true),
          ),
        );
      }
    });

    final result = decode(await service.exportJson());

    expect(result, isA<BackupDecodeSuccess>());
    final data = (result as BackupDecodeSuccess).document.data;
    expect(data.bookmarks, hasLength(501));
    expect(data.bookmarks.first.ayahId, 1);
    expect(data.bookmarks.last.ayahId, 501);
    expect(data.feelingSavedVerses, hasLength(501));
    expect(data.feelingSavedVerses.first.ayahId, 1);
    expect(data.feelingSavedVerses.last.ayahId, 501);
    expect(data.prayerLog, hasLength(501));
    expect(data.prayerLog.first.day, firstDay.add(const Duration(days: 1)));
    expect(data.prayerLog.last.day, firstDay.add(const Duration(days: 501)));
  });
}
