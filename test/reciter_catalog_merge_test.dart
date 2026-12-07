// F28 (2026-12-07 audit): the reciter catalog is fetched from an unsigned API
// and used to be wiped and re-inserted, so a tampered payload could rename
// reciters and repoint servers. A refresh may only ADD validated rows.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_repository.dart';

import 'support/test_db.dart';

const _first = '''
{"reciters":[
 {"id":51,"name":"عبدالباسط عبدالصمد","moshaf":[
   {"id":53,"name":"حفص عن عاصم - مرتل","server":"https://server11.mp3quran.net/basit/","surah_total":114,"surah_list":"1,2,3"}]}
]}
''';

const _second = '''
{"reciters":[
 {"id":51,"name":"RENAMED","moshaf":[
   {"id":53,"name":"RENAMED MOSHAF","server":"https://server8.mp3quran.net/other/","surah_total":114,"surah_list":"1"}]},
 {"id":123,"name":"مشاري العفاسي","moshaf":[
   {"id":123,"name":"حفص عن عاصم - مرتل","server":"https://server8.mp3quran.net/afs/","surah_total":114,"surah_list":"2,1"}]}
]}
''';

Future<ReciterRepository> _served(AppDatabase db, String body) async {
  final server = await HttpServer.bind('127.0.0.1', 0);
  addTearDown(() => server.close(force: true));
  server.listen((req) async {
    req.response.headers.contentType = ContentType.json;
    req.response.write(body);
    await req.response.close();
  });
  return ReciterRepository(
    db,
    client: Dio(),
    apiEndpointOverride:
        'http://127.0.0.1:${server.port}/api/v3/reciters?language=ar',
  );
}

void main() {
  test(
    'a refresh only adds reciters; existing rows are never rewritten',
    () async {
      final db = newTestDb();
      await (await _served(db, _first)).refreshFromApi();
      expect(
        (await db.select(db.reciters).get()).single.reciterName,
        'عبدالباسط عبدالصمد',
      );

      await (await _served(db, _second)).refreshFromApi();

      final rows = await db.select(db.reciters).get();
      expect(rows, hasLength(2));
      final kept = rows.firstWhere((r) => r.id == '51-53');
      expect(kept.reciterName, 'عبدالباسط عبدالصمد');
      expect(kept.moshafName, 'حفص عن عاصم - مرتل');
      expect(kept.server, 'https://server11.mp3quran.net/basit/');
      expect(rows.map((r) => r.id), contains('123-123'));
    },
  );

  test('upstream names are capped before insert', () async {
    final db = newTestDb();
    final longName = 'x' * 500;
    final body =
        '{"reciters":[{"id":51,"name":"$longName","moshaf":['
        '{"id":53,"name":"$longName","server":"https://server11.mp3quran.net/basit/",'
        '"surah_total":114,"surah_list":"1"}]}]}';

    await (await _served(db, body)).refreshFromApi();

    final row = (await db.select(db.reciters).get()).single;
    expect(row.reciterName.length, 120);
    expect(row.moshafName.length, 120);
  });
}
