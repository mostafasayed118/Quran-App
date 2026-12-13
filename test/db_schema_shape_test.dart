import 'package:flutter_test/flutter_test.dart';

import 'support/test_db.dart';

/// The on-disk shape of every drift table, pinned against PRAGMA
/// table_info. The declarations in lib/core/db/tables.dart are
/// generator-only (drift's DSL builders throw when called at runtime),
/// so the schema they generate is the contract migrations must preserve:
/// an accidental column rename, type change or primary-key change here
/// breaks an upgrade path that db_migration_*_test.dart then exercises.
void main() {
  Future<Map<String, String>> tableShapes() async {
    final db = newTestDb();
    addTearDown(db.close);
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type='table' "
          "AND name NOT LIKE 'sqlite_%'",
        )
        .get();
    final names =
        rows
            .map((r) => r.data['name'] as String)
            .where((n) => !n.startsWith('ayah_search'))
            .toList()
          ..sort();
    final shapes = <String, String>{};
    for (final name in names) {
      final cols = await db.customSelect('PRAGMA table_info($name)').get();
      shapes[name] = cols
          .map(
            (c) =>
                '${c.data['name']}:${c.data['type']}'
                ':${c.data['pk']}:${c.data['notnull']}',
          )
          .join(',');
    }
    return shapes;
  }

  test('the drift tables are exactly the eleven declared tables', () async {
    final shapes = await tableShapes();
    expect(
      shapes.keys,
      containsAll(<String>[
        'surahs',
        'ayahs',
        'bookmarks',
        'khatma_progress',
        'prayer_log',
        'installed_packs',
        'downloads',
        'settings_table',
        'reciters',
        'feeling_saved_verses',
        'hadith_entries',
      ]),
    );
    expect(shapes, hasLength(11));
  });

  test(
    'column names, types, keys and nullability match the declarations',
    () async {
      final shapes = await tableShapes();
      expect(
        shapes['surahs'],
        'id:INTEGER:1:1,name_ar:TEXT:0:1,name_en:TEXT:0:1,'
        'revelation_type:TEXT:0:1,ayah_count:INTEGER:0:1,'
        'pages_start:INTEGER:0:1,pages_end:INTEGER:0:1',
      );
      expect(
        shapes['ayahs'],
        'id:INTEGER:1:1,surah_id:INTEGER:0:1,number_in_surah:INTEGER:0:1,'
        'juz:INTEGER:0:1,page:INTEGER:0:1,line_start:INTEGER:0:0,'
        'line_end:INTEGER:0:0,text_uthmani:TEXT:0:1,text_imlaei:TEXT:0:1,'
        'sajda:INTEGER:0:1',
      );
      expect(
        shapes['bookmarks'],
        'id:INTEGER:1:1,ayah_id:INTEGER:0:1,created_at:INTEGER:0:1',
      );
      expect(
        shapes['khatma_progress'],
        'id:INTEGER:1:1,ayah_id:INTEGER:0:1,target_pages:INTEGER:0:1,'
        'updated_at:INTEGER:0:1',
      );
      expect(
        shapes['prayer_log'],
        'day:INTEGER:1:1,fajr:INTEGER:0:1,dhuhr:INTEGER:0:1,'
        'asr:INTEGER:0:1,maghrib:INTEGER:0:1,isha:INTEGER:0:1',
      );
      expect(
        shapes['installed_packs'],
        'pack_id:TEXT:1:1,kind:TEXT:0:1,language:TEXT:0:1,title:TEXT:0:1,'
        'size_mb:REAL:0:1,version:TEXT:0:1,installed_at:INTEGER:0:1',
      );
      expect(
        shapes['downloads'],
        'id:INTEGER:1:1,reciter_id:TEXT:0:1,surah_id:INTEGER:0:1,'
        'status:TEXT:0:1,bytes:INTEGER:0:1,path:TEXT:0:1',
      );
      expect(shapes['settings_table'], 'key:TEXT:1:1,value:TEXT:0:1');
      expect(
        shapes['reciters'],
        'id:TEXT:1:1,reciter_name:TEXT:0:1,moshaf_name:TEXT:0:1,'
        'server:TEXT:0:1,surah_list:TEXT:0:1,surah_total:INTEGER:0:1',
      );
      expect(
        shapes['feeling_saved_verses'],
        'id:INTEGER:1:1,ayah_id:INTEGER:0:1,feeling:TEXT:0:1,'
        'created_at:INTEGER:0:1',
      );
      expect(
        shapes['hadith_entries'],
        'pack_id:TEXT:1:1,ordinal:INTEGER:2:1,number:INTEGER:0:1,'
        'body:TEXT:0:1',
      );
    },
  );

  test('the ayah FTS index exists beside the drift tables', () async {
    final db = newTestDb();
    addTearDown(db.close);
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type='table' "
          "AND name='ayah_search'",
        )
        .get();
    expect(rows, hasLength(1));
    final cols = await db.customSelect('PRAGMA table_info(ayah_search)').get();
    expect(cols.single.data['name'], 'text_norm');
  });
}
