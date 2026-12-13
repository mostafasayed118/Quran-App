import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/recitation/data/audio_downloader.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_info_source.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_repository.dart';
import 'package:quran_yahdi/features/recitation/domain/reciter_info.dart';
import 'package:quran_yahdi/features/recitation/playback/playback_service.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_cubit.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_state.dart';

import 'support/controllable_playback_service.dart';
import 'support/test_db.dart';

class _NoReciters implements ReciterInfoSource {
  @override
  Future<ReciterInfo?> defaultReciter() async => null;
}

/// Records every downloader entry point playback could reach.
class _SpyDownloader extends AudioDownloader {
  _SpyDownloader(super.db);

  final List<String> calls = <String>[];

  @override
  Future<String?> downloadedPath(String rowId, int surahNumber) {
    calls.add('downloadedPath');
    return super.downloadedPath(rowId, surahNumber);
  }

  @override
  Future<File> downloadSurah({
    required ReciterRow reciter,
    required int surahNumber,
    void Function(int received, int total)? onProgress,
    DownloadCancelToken? cancelToken,
  }) {
    calls.add('downloadSurah');
    return super.downloadSurah(
      reciter: reciter,
      surahNumber: surahNumber,
      onProgress: onProgress,
      cancelToken: cancelToken,
    );
  }
}

void main() {
  const trustedServer = 'https://server.mp3quran.net/mp3';
  const untrustedServer = 'https://evil.example/mp3';

  late AppDatabase db;
  late ControllablePlaybackService service;
  late _SpyDownloader downloader;
  late PlaybackCubit cubit;

  setUp(() {
    db = newTestDb();
    service = ControllablePlaybackService();
    downloader = _SpyDownloader(db);
    cubit = PlaybackCubit(
      service: service,
      reciters: _NoReciters(),
      downloader: downloader,
    );
  });

  tearDown(() async {
    await cubit.close();
    await service.playing.close();
    await service.positionCtrl.close();
    await service.durationCtrl.close();
    await db.close();
  });

  ReciterInfo info(String server) => ReciterInfo(
    id: '51-53',
    reciterName: 'قارئ',
    moshafName: 'حفص',
    server: server,
    surahList: '1,2',
    surahTotal: 114,
  );

  test('an untrusted stored server neither plays nor downloads', () async {
    await cubit.playReciter(info(untrustedServer), 1);

    // The refusal is surfaced as a failure state (never silent), while
    // nothing is streamed or downloaded from the untrusted server.
    expect(
      cubit.state,
      const PlaybackState.failed(kind: PlaybackFailureKind.network),
    );
    expect(service.loaded, isEmpty);
    expect(downloader.calls, isEmpty);
  });

  test('a trusted stored server starts playback', () async {
    await cubit.playReciter(info(trustedServer), 1);

    expect(service.loaded, hasLength(1));
    expect(service.loaded.single.kind, PlaybackSourceKind.url);
    expect(
      service.loaded.single.uri.toString(),
      surahAudioUrl(trustedServer, 1),
    );
    expect(cubit.state, isA<PlaybackPlaying>());
  });
}
