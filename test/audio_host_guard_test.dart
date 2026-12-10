import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/recitation/data/audio_downloader.dart';

import 'support/test_db.dart';

ReciterRow _row(String server) => ReciterRow(
  id: '51-53',
  reciterName: 'عبدالباسط عبدالصمد',
  moshafName: 'حفص عن عاصم - مرتل',
  server: server,
  surahList: '1',
  surahTotal: 114,
);

void main() {
  late AppDatabase db;
  late Directory root;

  setUp(() async {
    db = newTestDb();
    root = await Directory.systemTemp.createTemp('qy_host_guard');
    await db
        .into(db.reciters)
        .insert(
          RecitersCompanion.insert(
            id: '51-53',
            reciterName: 'عبدالباسط عبدالصمد',
            moshafName: 'حفص عن عاصم - مرتل',
            server: 'PLACEHOLDER',
            surahList: '1',
            surahTotal: 114,
          ),
        );
  });

  tearDown(() async {
    await db.close();
    if (await root.exists()) await root.delete(recursive: true);
  });

  test(
    'an untrusted host is refused at download entry, before any fetch',
    () async {
      final downloader = AudioDownloader(
        db,
        audioRootResolver: () async => root,
      );
      await expectLater(
        downloader.downloadSurah(
          reciter: _row('https://evil.example/mp3'),
          surahNumber: 1,
        ),
        throwsA(
          isA<DownloadFailure>().having(
            (failure) => failure.message,
            'message',
            contains('untrusted'),
          ),
        ),
      );
      final rows = await db.select(db.downloads).get();
      expect(rows, isEmpty, reason: 'refusal happens before any transfer');
    },
  );

  test('a plain http local host is refused by the production check', () async {
    final downloader = AudioDownloader(db, audioRootResolver: () async => root);
    await expectLater(
      downloader.downloadSurah(
        reciter: _row('http://127.0.0.1:9/mp3'),
        surahNumber: 1,
      ),
      throwsA(isA<DownloadFailure>()),
    );
  });

  test('the injected seam admits a transfer-test local server', () async {
    final local = await HttpServer.bind('127.0.0.1', 0);
    addTearDown(() => local.close(force: true));
    local.listen((request) async {
      request.response.headers.contentLength = 3;
      request.response.add([1, 2, 3]);
      await request.response.close();
    });
    final downloader = AudioDownloader(
      db,
      serverTrustCheck: (_) => true,
      audioRootResolver: () async => root,
      retryDelay: null,
    );
    final file = await downloader.downloadSurah(
      reciter: _row('http://127.0.0.1:${local.port}/mp3'),
      surahNumber: 1,
    );
    expect(await file.length(), 3);
  });
}
