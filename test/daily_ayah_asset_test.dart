import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:quran_yahdi/core/db/app_database.dart';

/// The curated daily list must never drift from the shipped surah table: the
/// card shows the list's names, but the index and reader show the table's.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the daily list agrees with the shipped names and uthmani text',
    () async {
      final raw = await rootBundle.loadString('assets/data/daily_ayat.json');
      final doc = jsonDecode(raw) as Map<String, Object?>;
      final rows = (doc['ayat'] as List).cast<Map<String, Object?>>();
      expect(rows, hasLength(30));

      final dir = Directory.systemTemp.createTempSync('qy_daily_asset');
      addTearDown(() => dir.deleteSync(recursive: true));
      final copy = File(p.join(dir.path, 'asset.sqlite'))
        ..writeAsBytesSync(File('assets/db/quran.sqlite').readAsBytesSync());
      final db = AppDatabase(NativeDatabase(copy));
      addTearDown(db.close);

      // The shipped DB stores the private-use Hafs encoding; the daily list is
      // copied from the Unicode source beside it, so the text is checked there.
      final uthmani = <int, Map<String, Object?>>{};
      for (final row in rows) {
        final surah = row['surah'] as int;
        final ayah = row['ayah'] as int;
        final reason = 'surah $surah:$ayah';

        final names = await db
            .customSelect(
              'SELECT name_ar, name_en FROM surahs WHERE id = ?',
              variables: [Variable.withInt(surah)],
            )
            .getSingle();
        expect(
          row['surahNameAr'],
          names.read<String>('name_ar'),
          reason: '$reason ar',
        );
        expect(
          row['surahNameEn'],
          names.read<String>('name_en'),
          reason: '$reason en',
        );

        final text = uthmani[surah] ??= jsonDecode(
          await rootBundle.loadString('assets/quran/uthmani/$surah.json'),
        ) as Map<String, Object?>;
        expect(row['text'], text['$ayah'], reason: '$reason text');
      }
    },
  );
}
