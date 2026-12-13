import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/recitation/data/audio_downloader.dart';

import 'support/test_db.dart';

// P-020: the missing-resolver failure carries a typed code, never a raw
// English sentence that could be surfaced to the user.
void main() {
  test('coded failure carries the code and no sentence message', () {
    final failure = DownloadFailure.coded(
      DownloadFailureCode.audioRootNotConfigured,
      retryable: false,
    );

    expect(failure.code, DownloadFailureCode.audioRootNotConfigured);
    expect(failure.retryable, isFalse);
    expect(failure.message, failure.code!.name);
    expect(failure.message, isNot(contains(' ')));
    expect(failure.toString(), isNot(contains('\u2014')));
  });

  test('legacy constructors keep working and default to no code', () {
    expect(DownloadFailure('network').code, isNull);
    expect(DownloadFailure.permanent('404').code, isNull);
    expect(DownloadFailure.outOfSpace().outOfSpace, isTrue);
  });

  test('download without a root resolver fails with the typed code', () async {
    final db = newTestDb();
    addTearDown(db.close);
    await db
        .into(db.reciters)
        .insert(
          RecitersCompanion.insert(
            id: '51-53',
            reciterName: 'reciter',
            moshafName: 'moshaf',
            server: 'https://server11.mp3quran.net/basit/',
            surahList: '1',
            surahTotal: 114,
          ),
        );
    final reciter = await db.select(db.reciters).getSingle();
    final downloader = AudioDownloader(
      db,
      serverTrustCheck: (_) => true,
      dio: Dio(),
    );

    await expectLater(
      downloader.downloadSurah(reciter: reciter, surahNumber: 1),
      throwsA(
        isA<DownloadFailure>()
            .having(
              (f) => f.code,
              'code',
              DownloadFailureCode.audioRootNotConfigured,
            )
            .having((f) => f.retryable, 'retryable', isFalse)
            .having((f) => f.message, 'message', isNot(contains(' '))),
      ),
    );
  });
}
