import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_repository.dart';

import 'support/test_db.dart';

class _BodyAdapter implements HttpClientAdapter {
  _BodyAdapter(this.body);

  final String body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(body, 200);

  @override
  void close({bool force = false}) {}
}

ReciterRepository _repo(AppDatabase db, HttpClientAdapter adapter) {
  final dio = Dio()..httpClientAdapter = adapter;
  return ReciterRepository(
    db,
    client: dio,
    apiEndpointOverride: 'https://catalog.example.test/reciters',
  );
}

ReciterRow _row({required String id, required String name}) => ReciterRow(
  id: id,
  reciterName: name,
  moshafName: 'مرتل',
  server: 'https://x/',
  surahList: '1',
  surahTotal: 114,
);

Future<void> _seedReciter(AppDatabase db, String id, String name) => db
    .into(db.reciters)
    .insert(
      RecitersCompanion.insert(
        id: id,
        reciterName: name,
        moshafName: 'مرتل',
        server: 'https://server.example/mp3',
        surahList: '1',
        surahTotal: 114,
      ),
    );

void main() {
  group('sortReciters tie-breaks', () {
    test('equal rank falls back to name, then to id', () {
      final sorted = sortReciters([
        _row(id: '98-1', name: 'بي'),
        _row(id: '97-1', name: 'ألف'),
        _row(id: '96-1', name: 'ألف'),
        _row(id: '99-1', name: 'ألف'),
      ]);
      expect(sorted.map((r) => r.id).toList(), [
        '96-1',
        '97-1',
        '99-1',
        '98-1',
      ]);
    });

    test('isFeaturedReciterRow reads the leading id only', () {
      expect(isFeaturedReciterRow(_row(id: '51-53', name: 'ع')), isTrue);
      expect(isFeaturedReciterRow(_row(id: '52-53', name: 'ع')), isFalse);
      expect(isFeaturedReciterRow(_row(id: 'x-53', name: 'ع')), isFalse);
    });
  });

  group('refreshFromApi malformed shells', () {
    test(
      'an empty body is rejected as malformed JSON, stores nothing',
      () async {
        final db = newTestDb();
        final repo = _repo(db, _BodyAdapter(''));
        await expectLater(
          repo.refreshFromApi(),
          throwsA(isA<FormatException>()),
        );
        expect(await db.select(db.reciters).get(), isEmpty);
      },
    );

    test('a non-object payload is rejected', () async {
      final db = newTestDb();
      final repo = _repo(db, _BodyAdapter(jsonEncode(<int>[1, 2, 3])));
      await expectLater(repo.refreshFromApi(), throwsA(isA<StateError>()));
      expect(await db.select(db.reciters).get(), isEmpty);
    });

    test('a payload without the reciters list is rejected', () async {
      final db = newTestDb();
      final repo = _repo(db, _BodyAdapter(jsonEncode({'other': <Object?>[]})));
      await expectLater(repo.refreshFromApi(), throwsA(isA<StateError>()));
      expect(await db.select(db.reciters).get(), isEmpty);
    });

    test(
      'a payload with trusted rows but no featured reciter fails the floor',
      () async {
        final db = newTestDb();
        final body = jsonEncode({
          'reciters': [
            {
              'id': 777,
              'name': 'غير مميز',
              'moshaf': [
                {
                  'id': 1,
                  'name': 'مرتل',
                  'server': 'https://server11.mp3quran.net/x/',
                  'surah_total': 114,
                  'surah_list': '1',
                },
              ],
            },
          ],
        });
        final repo = _repo(db, _BodyAdapter(body));
        await expectLater(repo.refreshFromApi(), throwsA(isA<StateError>()));
        expect(await db.select(db.reciters).get(), isEmpty);
      },
    );
  });

  group('defaultReciter', () {
    test('the stored selection wins when it exists', () async {
      final db = newTestDb();
      await _seedReciter(db, '123-123', 'مشاري');
      await _seedReciter(db, '51-53', 'عبدالباسط');
      final repo = ReciterRepository(db);
      await repo.selectMoshaf('123-123');

      final info = await repo.defaultReciter();
      expect(info, isNotNull);
      expect(info!.id, '123-123');
    });

    test('a stale selection falls back to the first featured row', () async {
      final db = newTestDb();
      await _seedReciter(db, '123-123', 'مشاري');
      await _seedReciter(db, '51-53', 'عبدالباسط');
      final repo = ReciterRepository(db);
      await repo.selectMoshaf('gone-123');

      final info = await repo.defaultReciter();
      expect(info, isNotNull);
      expect(info!.id, '51-53');
    });

    test('an empty catalog yields null', () async {
      final db = newTestDb();
      final repo = ReciterRepository(db);
      expect(await repo.defaultReciter(), isNull);
    });
  });

  group('ayahTeasersFor', () {
    test(
      'returns the opening ayah text per surah, empty stays empty',
      () async {
        final db = newTestDb();
        await db
            .into(db.ayahs)
            .insert(
              AyahsCompanion.insert(
                id: const Value(1),
                surahId: 2,
                numberInSurah: 1,
                juz: 1,
                page: 2,
                textUthmani: 'الم',
                textImlaei: 'الم plain',
              ),
            );
        await db
            .into(db.ayahs)
            .insert(
              AyahsCompanion.insert(
                id: const Value(2),
                surahId: 2,
                numberInSurah: 2,
                juz: 1,
                page: 2,
                textUthmani: 'ذلك',
                textImlaei: 'ذلك plain',
              ),
            );
        final repo = ReciterRepository(db);

        expect(await repo.ayahTeasersFor(const []), isEmpty);
        expect(await repo.ayahTeasersFor([2, 9]), {2: 'الم plain'});
      },
    );
  });
}
