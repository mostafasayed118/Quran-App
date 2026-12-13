import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/domain/audio_integrity.dart';
import 'package:quran_yahdi/features/recitation/data/audio_downloader.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_repository.dart';

import 'support/test_db.dart';

class _Adapter implements HttpClientAdapter {
  Future<ResponseBody> Function(RequestOptions options)? handler;
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final scripted = handler;
    if (scripted == null) throw StateError('unexpected request');
    return scripted(options);
  }

  @override
  void close({bool force = false}) {}
}

class _ThrowingManifestSource implements AudioIntegritySource {
  @override
  Future<AudioManifest?> manifest() async =>
      throw StateError('manifest store exploded');
}

ResponseBody _reply(
  List<int> bytes, {
  int status = 200,
  Map<String, String> extraHeaders = const {},
  Stream<Uint8List>? stream,
}) {
  return ResponseBody(
    stream ?? Stream<Uint8List>.value(Uint8List.fromList(bytes)),
    status,
    headers: <String, List<String>>{
      Headers.contentLengthHeader: ['${bytes.length}'],
      Headers.contentTypeHeader: ['audio/mpeg'],
      for (final entry in extraHeaders.entries) entry.key: [entry.value],
    },
  );
}

Matcher _downloadFailure(String needle) => isA<DownloadFailure>().having(
  (e) => e.message,
  'message',
  contains(needle),
);

void main() {
  late AppDatabase db;
  late Directory tempRoot;
  late Directory reciterDir;
  late File target;
  late File part;
  late File validatorFile;
  late _Adapter adapter;
  late ReciterRow reciter;

  setUp(() async {
    db = newTestDb();
    tempRoot = await Directory.systemTemp.createTemp('qy_audio_edges');
    reciterDir = Directory(
      '${tempRoot.path}${Platform.pathSeparator}audio'
      '${Platform.pathSeparator}r1',
    );
    await reciterDir.create(recursive: true);
    target = File(
      '${reciterDir.path}${Platform.pathSeparator}${surahAudioFileName(1)}',
    );
    part = File('${target.path}.part');
    validatorFile = File('${part.path}.validator');
    adapter = _Adapter();
    await db
        .into(db.reciters)
        .insert(
          RecitersCompanion.insert(
            id: 'r1',
            reciterName: 'Reciter One',
            moshafName: 'Murattal',
            server: 'https://cdn.example/audio/',
            surahList: '1,2',
            surahTotal: 114,
          ),
        );
    reciter = await (db.select(db.reciters)).getSingle();
  });

  tearDown(() async {
    await tempRoot.delete(recursive: true);
  });

  AudioDownloader downloader({
    Duration? retryDelay,
    AudioIntegritySource? source,
  }) => AudioDownloader(
    db,
    serverTrustCheck: (_) => true,
    dio: Dio()..httpClientAdapter = adapter,
    audioRootResolver: () async => tempRoot,
    integritySource: source,
    integrityPublicKey: '',
    retryDelay: retryDelay,
  );

  test(
    'a manifest source failure fails open: the download still lands',
    () async {
      adapter.handler = (_) async => _reply('audio-bytes'.codeUnits);
      final dl = downloader(source: _ThrowingManifestSource());

      final file = await dl.downloadSurah(reciter: reciter, surahNumber: 1);

      expect(await file.readAsString(), 'audio-bytes');
      expect(await dl.isDownloaded('r1', 1), isTrue);
    },
  );

  test('a cancel landing during the retry pause stops the retry', () async {
    adapter.handler = (_) async => _reply('nope'.codeUnits, status: 500);
    final token = DownloadCancelToken();
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 100), token.cancel),
    );
    final dl = downloader(retryDelay: const Duration(milliseconds: 600));

    await expectLater(
      dl.downloadSurah(reciter: reciter, surahNumber: 1, cancelToken: token),
      throwsA(isA<DioException>()),
    );
    expect(adapter.requests, hasLength(1));
  });

  test(
    'a resume the host continues at the wrong offset is discarded',
    () async {
      await part.writeAsBytes('12345'.codeUnits, flush: true);
      await validatorFile.writeAsString('v1', flush: true);
      adapter.handler = (_) async => _reply(
        '67890'.codeUnits,
        status: 206,
        extraHeaders: const {'content-range': 'bytes 999-1003/1004'},
      );
      final dl = downloader();

      await expectLater(
        dl.downloadSurah(reciter: reciter, surahNumber: 1),
        throwsA(_downloadFailure('unexpected range start')),
      );

      expect(adapter.requests.single.headers['range'], 'bytes=5-');
      expect(part.existsSync(), isFalse);
      expect(validatorFile.existsSync(), isFalse);
      expect(await dl.isDownloaded('r1', 1), isFalse);
    },
  );

  test('a stale validator with no prefix is deleted on a fresh 200', () async {
    await validatorFile.writeAsString('stale-v', flush: true);
    adapter.handler = (_) async => _reply('fresh-audio'.codeUnits);
    final dl = downloader();

    final file = await dl.downloadSurah(reciter: reciter, surahNumber: 1);

    expect(await file.readAsString(), 'fresh-audio');
    expect(validatorFile.existsSync(), isFalse);
  });

  test(
    'an unreadable validator restarts from zero with the full body',
    () async {
      await part.writeAsBytes('prefix'.codeUnits, flush: true);
      await validatorFile.writeAsBytes(const [0xFF, 0xFE, 0xFD], flush: true);
      adapter.handler = (_) async => _reply('full-content'.codeUnits);
      final dl = downloader();

      final file = await dl.downloadSurah(reciter: reciter, surahNumber: 1);

      expect(await file.readAsString(), 'full-content');
    },
  );

  test(
    'an empty 200 body is permanent: never promoted as a done file',
    () async {
      adapter.handler = (_) async => _reply(const []);
      final dl = downloader();

      await expectLater(
        dl.downloadSurah(reciter: reciter, surahNumber: 1),
        throwsA(
          isA<DownloadFailure>()
              .having((e) => e.retryable, 'retryable', isFalse)
              .having((e) => e.message, 'message', contains('empty')),
        ),
      );

      expect(target.existsSync(), isFalse);
      expect(await dl.isDownloaded('r1', 1), isFalse);
    },
  );

  test(
    'a full disk mid-stream maps to the typed out-of-space failure',
    () async {
      Stream<Uint8List> failing() async* {
        yield Uint8List.fromList(const [1, 2, 3]);
        throw FileSystemException('No space left on device', part.path);
      }

      adapter.handler = (_) async =>
          _reply(const [1, 2, 3], stream: failing(), extraHeaders: const {});
      // Declare a larger body so the stream (not the size guard) fails first.
      final dl = downloader();

      await expectLater(
        dl.downloadSurah(reciter: reciter, surahNumber: 1),
        throwsA(
          isA<DownloadFailure>().having(
            (e) => e.outOfSpace,
            'outOfSpace',
            isTrue,
          ),
        ),
      );
    },
  );

  test(
    're-downloading replaces the previous file and leaves no backup',
    () async {
      adapter.handler = (_) async => _reply('version-one!'.codeUnits);
      final dl = downloader();
      await dl.downloadSurah(reciter: reciter, surahNumber: 1);

      adapter.handler = (_) async => _reply('version-two-longer!'.codeUnits);
      final file = await dl.downloadSurah(reciter: reciter, surahNumber: 1);

      expect(await file.readAsString(), 'version-two-longer!');
      expect(File('${target.path}.bak').existsSync(), isFalse);
      expect(await dl.isDownloaded('r1', 1), isTrue);
    },
  );
}
