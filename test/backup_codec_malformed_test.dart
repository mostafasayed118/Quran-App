import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/features/backup/data/backup_codec.dart';

String _raw(Object? data) => jsonEncode({
  'app': kBackupAppId,
  'format': kBackupFormat,
  'exportedAt': '2026-12-13T00:00:00.000Z',
  'schemaVersion': 2,
  'data': data,
});

BackupDecodeSuccess _successOf(String raw) {
  final result = decode(raw);
  expect(result, isA<BackupDecodeSuccess>());
  return result as BackupDecodeSuccess;
}

void main() {
  test('a non-map data section decodes to an empty document, counted once', () {
    final result = _successOf(_raw('not-a-map'));

    expect(result.skippedEntries, 1);
    expect(result.document.data.bookmarks, isEmpty);
    expect(result.document.data.feelingSavedVerses, isEmpty);
    expect(result.document.data.khatma, isEmpty);
    expect(result.document.data.prayerLog, isEmpty);
    expect(result.document.data.lastReadAyahId, isNull);
    expect(result.document.data.tasbih, isNull);
    expect(result.document.data.settings, isEmpty);
  });

  test(
    'a missing data section decodes to an empty document, nothing skipped',
    () {
      final result = _successOf(_raw(null));

      expect(result.skippedEntries, 0);
      expect(result.document.data.bookmarks, isEmpty);
      expect(result.document.data.settings, isEmpty);
    },
  );

  test('wrong-shaped sections are skipped entry-wise, never half-read', () {
    final result = _successOf(
      _raw({
        'bookmarks': 'not-a-list',
        'feelingSavedVerses': 42,
        'lastRead': {'ayahId': 7},
        'khatma': <String, Object?>{},
        'prayerLog': 'not-a-list',
        'tasbih': 42,
        'settings': ['not-a-map'],
      }),
    );

    // bookmarks, feelings, khatma, prayerLog, tasbih and settings each count
    // one skipped entry; the one well-formed lastRead survives.
    expect(result.skippedEntries, 6);
    expect(result.document.data.bookmarks, isEmpty);
    expect(result.document.data.feelingSavedVerses, isEmpty);
    expect(result.document.data.khatma, isEmpty);
    expect(result.document.data.prayerLog, isEmpty);
    expect(result.document.data.tasbih, isNull);
    expect(result.document.data.settings, isEmpty);
    expect(result.document.data.lastReadAyahId, 7);
  });
}
