import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/domain/audio_integrity.dart';
import 'package:quran_yahdi/core/utils/canonical_json.dart';
import 'package:quran_yahdi/features/recitation/data/audio_downloader.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_info_source.dart';
import 'package:quran_yahdi/features/recitation/domain/reciter_info.dart';
import 'package:quran_yahdi/features/recitation/playback/playback_service.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_cubit.dart';
import 'package:quran_yahdi/features/recitation/presentation/playback/playback_state.dart';

import 'support/test_db.dart';

// P-008: an authentic audio integrity manifest pins the downloaded bytes.
// The manifest here is a TEST manifest over fixture bytes; no production
// manifest or hash is invented by the app.

final List<int> _bytes = List<int>.generate(4096, (i) => i % 251);
String get _goodSha => sha256.convert(_bytes).toString();

AudioManifest _manifestFor(String sha, {int? bytes = 4096, String? signature}) {
  return AudioManifest(
    entries: {'51-53/2': AudioIntegrityEntry(sha256: sha, bytes: bytes)},
    signature: signature,
  );
}

class _RecordingService implements PlaybackService {
  final List<PlaybackSource> loaded = <PlaybackSource>[];

  @override
  Stream<bool> playingStream() => const Stream<bool>.empty();

  @override
  Stream<Duration> positionStream() => const Stream<Duration>.empty();

  @override
  Stream<Duration?> durationStream() => const Stream<Duration?>.empty();

  @override
  Future<void> loadAndPlay(PlaybackSource source) async => loaded.add(source);

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> stop() async {}
}

class _NoReciters implements ReciterInfoSource {
  @override
  Future<ReciterInfo?> defaultReciter() async => null;
}

void main() {
  late AppDatabase db;
  late Directory tempRoot;
  HttpServer? server;

  setUp(() async {
    db = newTestDb();
    tempRoot = await Directory.systemTemp.createTemp('qy_audio_manifest');
    await db
        .into(db.reciters)
        .insert(
          RecitersCompanion.insert(
            id: '51-53',
            reciterName: 'reciter',
            moshafName: 'moshaf',
            server: 'PLACEHOLDER',
            surahList: '1,2',
            surahTotal: 114,
          ),
        );
  });

  tearDown(() async {
    await server?.close(force: true);
    await tempRoot.delete(recursive: true);
  });

  Future<AudioDownloader> serve(
    AudioManifest manifest, {
    String? publicKey,
    void Function(HttpRequest)? handler,
  }) async {
    server = await HttpServer.bind('127.0.0.1', 0);
    server!.listen((req) {
      final h = handler;
      if (h != null) {
        h(req);
      } else {
        req.response.add(_bytes);
        req.response.close();
      }
    });
    final base = 'http://127.0.0.1:${server!.port}/';
    await (db.update(db.reciters)..where((r) => r.id.equals('51-53'))).write(
      RecitersCompanion(server: Value(base)),
    );
    return AudioDownloader(
      db,
      serverTrustCheck: (_) => true,
      dio: Dio(),
      audioRootResolver: () async => tempRoot,
      integritySource: StaticAudioIntegritySource(manifest),
      integrityPublicKey: publicKey,
    );
  }

  test('manifest parsing rejects a foreign format and bad entries', () {
    expect(AudioManifest.tryParse({'format': 'other'}), isNull);
    expect(AudioManifest.tryParse('nope'), isNull);
    final parsed = AudioManifest.tryParse({
      'format': AudioManifest.format,
      'entries': {
        '51-53/2': {'sha256': _goodSha, 'bytes': 4096},
        'bad-key': {'sha256': _goodSha},
        '51-53/3': {'sha256': 'xyz'},
      },
    });
    expect(parsed!.entries.keys, ['51-53/2']);
    expect(parsed.entryFor('51-53', 2)?.bytes, 4096);
    expect(parsed.entryFor('51-53', 9), isNull);
  });

  test('correct bytes are promoted and verify at playback time', () async {
    final downloader = await serve(_manifestFor(_goodSha));
    final reciter = await db.select(db.reciters).getSingle();

    final file = await downloader.downloadSurah(
      reciter: reciter,
      surahNumber: 2,
    );

    expect(await file.length(), 4096);
    expect(await downloader.isDownloaded('51-53', 2), isTrue);
    expect(await downloader.verifyDownloadedAt('51-53', 2, file.path), isTrue);

    // Tamper the file on disk: the playback-time pin must now refuse it.
    await file.writeAsBytes(List<int>.filled(4096, 7));
    expect(await downloader.verifyDownloadedAt('51-53', 2, file.path), isFalse);
  });

  test('hash mismatch discards the part and fails permanently', () async {
    final wrongSha = sha256.convert(List<int>.filled(4096, 9)).toString();
    final downloader = await serve(_manifestFor(wrongSha));
    final reciter = await db.select(db.reciters).getSingle();

    await expectLater(
      downloader.downloadSurah(reciter: reciter, surahNumber: 2),
      throwsA(
        isA<DownloadFailure>()
            .having(
              (f) => f.code,
              'code',
              DownloadFailureCode.integrityMismatch,
            )
            .having((f) => f.retryable, 'retryable', isFalse),
      ),
    );
    expect(await downloader.downloadedPath('51-53', 2), isNull);
    final part = File('${tempRoot.path}/audio/51-53/002.mp3.part');
    expect(await part.exists(), isFalse);
  });

  test('a resumed prefix is hashed into the whole-file digest', () async {
    final downloader = await serve(
      _manifestFor(_goodSha),
      handler: (req) {
        final range = req.headers.value(HttpHeaders.rangeHeader) ?? '';
        final start = int.tryParse(
          RegExp(r'bytes=(\d+)-').firstMatch(range)?.group(1) ?? '',
        );
        if (start != null) {
          req.response.statusCode = 206;
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-4095/4096',
          );
          req.response.headers.set(HttpHeaders.etagHeader, 'v1');
          req.response.add(_bytes.sublist(start));
        } else {
          req.response.headers.set(HttpHeaders.etagHeader, 'v1');
          req.response.add(_bytes);
        }
        req.response.close();
      },
    );
    final folder = Directory('${tempRoot.path}/audio/51-53')
      ..createSync(recursive: true);
    await File('${folder.path}/002.mp3.part')
        .writeAsBytes(_bytes.sublist(0, 2048));
    await File('${folder.path}/002.mp3.part.validator').writeAsString('v1');
    final reciter = await db.select(db.reciters).getSingle();

    final file = await downloader.downloadSurah(
      reciter: reciter,
      surahNumber: 2,
    );

    expect(await file.readAsBytes(), _bytes);
    expect(await downloader.verifyDownloadedAt('51-53', 2, file.path), isTrue);
  });

  test(
    'a bad manifest signature rejects the manifest, not the download',
    () async {
      final keyPair = await Ed25519().newKeyPair();
      final publicKey = await keyPair.extractPublicKey();
      final wrongSigner = await Ed25519().newKeyPair();
      final unsigned = _manifestFor('0' * 64).unsignedJson();
      final signature = await Ed25519().sign(
        utf8.encode(canonicalJson(unsigned)),
        keyPair: wrongSigner,
      );
      final manifest = _manifestFor(
        '0' * 64,
        signature: base64Encode(signature.bytes),
      );
      final downloader = await serve(
        manifest,
        publicKey: base64Encode(publicKey.bytes),
      );
      final reciter = await db.select(db.reciters).getSingle();

      // The manifest does not authenticate, so nothing is enforced: the
      // download follows the legacy guards and succeeds.
      final file = await downloader.downloadSurah(
        reciter: reciter,
        surahNumber: 2,
      );
      expect(await file.exists(), isTrue);
      expect(
        await downloader.verifyDownloadedAt('51-53', 2, file.path),
        isTrue,
      );
    },
  );

  test('a validly signed manifest is enforced', () async {
    final keyPair = await Ed25519().newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    final unsigned = _manifestFor(_goodSha).unsignedJson();
    final signature = await Ed25519().sign(
      utf8.encode(canonicalJson(unsigned)),
      keyPair: keyPair,
    );
    final manifest = _manifestFor(
      _goodSha,
      signature: base64Encode(signature.bytes),
    );
    final downloader = await serve(
      manifest,
      publicKey: base64Encode(publicKey.bytes),
    );
    final reciter = await db.select(db.reciters).getSingle();

    final file = await downloader.downloadSurah(
      reciter: reciter,
      surahNumber: 2,
    );
    expect(await downloader.verifyDownloadedAt('51-53', 2, file.path), isTrue);
  });

  test('playback refuses a downloaded file that fails its pin', () async {
    final downloader = await serve(_manifestFor(_goodSha));
    final reciter = await db.select(db.reciters).getSingle();
    final file = await downloader.downloadSurah(
      reciter: reciter,
      surahNumber: 2,
    );
    await file.writeAsBytes(List<int>.filled(4096, 3));

    final service = _RecordingService();
    final cubit = PlaybackCubit(
      service: service,
      reciters: _NoReciters(),
      downloader: downloader,
      backgroundActive: () => true,
    );
    addTearDown(cubit.close);

    await cubit
        .playReciter(
          const ReciterInfo(
            id: '51-53',
            reciterName: 'reciter',
            moshafName: 'moshaf',
            server: 'https://server11.mp3quran.net/basit/',
            surahList: '1,2',
            surahTotal: 114,
          ),
          2,
        )
        .timeout(const Duration(seconds: 15));

    expect(service.loaded, isEmpty);
    expect(
      cubit.state,
      isA<PlaybackFailed>().having(
        (s) => s.kind,
        'kind',
        PlaybackFailureKind.network,
      ),
    );
    expect(await downloader.isDownloaded('51-53', 2), isFalse);
  });
}
