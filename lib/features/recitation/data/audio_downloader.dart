import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:meta/meta.dart';
import 'package:quran_yahdi/core/utils/app_log.dart';

import '../../../core/db/app_database.dart';
import '../../../core/domain/audio_integrity.dart';
import '../../../core/utils/download_limits.dart';
import '../../../core/utils/progress_throttle.dart';
import '../../../core/utils/signed_document.dart';
import '../../../core/utils/trusted_redirect.dart';
import 'download_registry.dart';
import 'download_status.dart';
import 'reciter_repository.dart';

part 'audio_downloader_fetch.dart';

part 'audio_download_types.dart';

/// Downloads surah audio files and tracks them in the database.
class AudioDownloader {
  AudioDownloader(
    this._db, {
    Dio? dio,
    Future<Directory> Function()? audioRootResolver,
    AudioIntegritySource? integritySource,
    String? integrityPublicKey,
    bool Function(String server)? serverTrustCheck,
    this.retryDelay = const Duration(seconds: 3),
  }) : _serverTrustCheck = serverTrustCheck ?? isTrustedAudioServer,
       _integritySource = integritySource,
       _integrityPublicKey = integrityPublicKey ?? audioManifestPublicKeyB64,
       _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: _connectTimeout,
               receiveTimeout: _receiveTimeout,
             ),
           ),
       _audioRoot = audioRootResolver;

  /// The compile-time Ed25519 public key an audio manifest must be signed
  /// with (`--dart-define=QURAN_AUDIO_MANIFEST_PUBLIC_KEY=...`). Empty until
  /// the owner publishes a manifest: then only unsigned manifests from an
  /// injected source (tests, a future bundled asset) are enforced.
  static const String audioManifestPublicKeyB64 = String.fromEnvironment(
    'QURAN_AUDIO_MANIFEST_PUBLIC_KEY',
  );

  final AppDatabase _db;
  final Dio _dio;

  /// Defense-in-depth host guard at download entry: production checks the
  /// catalog allowlist ([isTrustedAudioServer]); transfer tests inject an
  /// allow-all seam for their local HTTP server instead of weakening it.
  final bool Function(String server) _serverTrustCheck;

  final Future<Directory> Function()? _audioRoot;
  final AudioIntegritySource? _integritySource;
  final String _integrityPublicKey;
  Future<AudioManifest?>? _manifestInFlight;

  /// Pause before the single automatic retry of a failed transfer.
  ///
  /// Injected so tests can wait zero; null disables the retry entirely.
  final Duration? retryDelay;

  /// Hosts that answered a `Range` request with 200 (range unsupported).
  ///
  /// A cheap per-host capability probe: a host that ignored the header once is
  /// not asked again for this process's lifetime, so a resume attempt costs a
  /// whole-file download at most once per host.
  final Set<String> _hostsWithoutRange = <String>{};

  /// The `downloads` table and the files it points at.
  late final DownloadRegistry _registry = DownloadRegistry(
    _db,
    root: _root,
    folderName: audioFolderName,
  );

  /// Folder name under the app documents directory: 'audio'.
  static const audioFolderName = 'audio';

  /// Redirect hops honoured before the download is failed. Every hop is
  /// re-validated instead of letting the transport follow the CDN wherever
  /// it likes; a sha256 pin additionally applies when an authentic audio
  /// integrity manifest covers the surah.
  static const int maxRedirectHops = 3;

  /// Guard against a lying/compromised host streaming unbounded bytes:
  /// up to 2x the sent content-length plus 64 KiB slack, never above the
  /// [maxAcceptedBytesCeiling] absolute ceiling (a surah mp3 is ~1-2 MB) —
  /// a host that lies *large* about its content-length must not raise the
  /// accepted size along with it.
  static const int maxAcceptedBytesCeiling = 64 << 20;

  @visibleForTesting
  /// Byte cap accepted for a download, derived from the declared size.
  static int maxAcceptedBytes(int declaredTotal) =>
      guardedByteCap(declaredTotal, ceiling: maxAcceptedBytesCeiling);

  Future<Directory> _root() async {
    final resolver = _audioRoot;
    if (resolver != null) return resolver();
    // Developer detail stays in the debug log; callers only see the code.
    appLog(
      'audioRootResolver not configured, call ensureAudioBindings() first',
      name: 'quran_yahdi/downloads',
    );
    throw DownloadFailure.coded(
      DownloadFailureCode.audioRootNotConfigured,
      retryable: false,
    );
  }

  /// The manifest to enforce, or null (the legacy shape guards alone).
  ///
  /// A manifest is enforced only when it is authentic: with a configured
  /// public key it must carry a valid signature; without one, a signed
  /// manifest cannot be trusted and is ignored. A source failure also fails
  /// open, exactly like an absent manifest, so integrity plumbing can never
  /// brick downloads before the owner publishes real data.
  Future<AudioManifest?> _enforcedManifest() {
    final source = _integritySource;
    if (source == null) return Future<AudioManifest?>.value(null);
    final inFlight = _manifestInFlight;
    if (inFlight != null) return inFlight;
    final future = () async {
      try {
        final manifest = await source.manifest();
        if (manifest == null) return null;
        final signature = manifest.signature;
        if (signature != null) {
          if (_integrityPublicKey.isEmpty) return null;
          final authentic = await verifySignedDocument(
            publicKeyB64: _integrityPublicKey,
            signature: signature,
            document: manifest.unsignedJson(),
          );
          if (!authentic) {
            appLog(
              'audio manifest signature rejected',
              name: 'quran_yahdi/downloads',
            );
            return null;
          }
          return manifest;
        }
        // Unsigned manifest: enforceable only when no key is configured
        // (tests and a future bundled asset). With a key, it is refused.
        return _integrityPublicKey.isEmpty ? manifest : null;
      } on Object catch (error, stackTrace) {
        appLog(
          'audio manifest load failed',
          name: 'quran_yahdi/downloads',
          error: error,
          stackTrace: stackTrace,
        );
        return null;
      }
    }();
    _manifestInFlight = future;
    future.whenComplete(() {
      if (identical(_manifestInFlight, future)) _manifestInFlight = null;
    }).ignore();
    return future;
  }

  /// The pinned entry for one surah, when an authentic manifest covers it.
  Future<AudioIntegrityEntry?> _expectedEntry(
    String rowId,
    int surahNumber,
  ) async {
    final manifest = await _enforcedManifest();
    return manifest?.entryFor(rowId, surahNumber);
  }

  /// Whether the downloaded file at [path] matches its pinned entry.
  ///
  /// True when nothing pins the file (no manifest, or no entry for it): the
  /// historical behaviour. The whole file is hashed so a tampered download
  /// is refused at playback instead of being played as-is.
  Future<bool> verifyDownloadedAt(
    String rowId,
    int surahNumber,
    String path,
  ) async {
    final entry = await _expectedEntry(rowId, surahNumber);
    if (entry == null) return true;
    final file = File(path);
    if (entry.bytes != null && await file.length() != entry.bytes) {
      return false;
    }
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString() == entry.sha256;
  }

  /// Reconciles rows and dot-part files left by a killed process.
  ///
  /// A row that still says `downloading`/`queued` but has a complete target
  /// file is promoted to `done`; a row without a usable file becomes `failed`
  /// so it is retryable. A `.part` that belongs to a known, unfinished row is
  /// **kept** — it is resume material — and only orphan parts (no row at all)
  /// are removed. This must run before any new download starts.
  Future<void> reconcileOnStart() => _registry.reconcile();

  /// Whether a failed attempt is worth one immediate retry.
  ///
  /// Network errors, timeouts, truncated bodies and the range mismatch (the
  /// prefix was already discarded) are transient. A body that exceeds its
  /// declared size is a lying host and is marked permanent, like a 4xx other
  /// than 408/416/429 (404 on a missing surah, 403 on a blocked host): retrying
  /// those would only burn the queue.
  static bool _isRetryable(Object error) {
    if (error is DownloadFailure) return error.retryable;
    if (error is DioException) {
      final status = error.response?.statusCode ?? 0;
      if (status == 0) return true;
      return status == 408 || status == 416 || status == 429 || status >= 500;
    }
    return false;
  }

  /// Downloads one surah for [reciter]; reports progress and honours [cancelToken].
  ///
  /// Interrupted transfers resume: an existing `<target>.part` is continued
  /// with an HTTP `Range` request when the host honours it (206), and the
  /// transfer restarts from zero when it does not (200). The part survives a
  /// failure on purpose, so the retry below (and the next user attempt) resumes
  /// instead of re-downloading the whole surah.
  Future<File> downloadSurah({
    required ReciterRow reciter,
    required int surahNumber,
    void Function(int received, int total)? onProgress,
    DownloadCancelToken? cancelToken,
  }) async {
    final token = cancelToken?.dioToken;
    try {
      return await _downloadAttempt(
        reciter: reciter,
        surahNumber: surahNumber,
        onProgress: onProgress,
        cancelToken: token,
      );
    } on Object catch (error) {
      final cancelled = cancelToken?.isCancelled ?? false;
      final delay = retryDelay;
      if (cancelled || delay == null || !_isRetryable(error)) rethrow;
      // One resume retry: a flaky CDN hop must not cost the whole file.
      await Future<void>.delayed(delay);
      if (cancelToken?.isCancelled ?? false) rethrow;
      return _downloadAttempt(
        reciter: reciter,
        surahNumber: surahNumber,
        onProgress: onProgress,
        cancelToken: token,
      );
    }
  }

  Future<File> _downloadAttempt({
    required ReciterRow reciter,
    required int surahNumber,
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    // Refuse before any network or file work when the row's server is not
    // in the trusted set (legacy or edited catalog rows included).
    if (!_serverTrustCheck(reciter.server)) {
      throw DownloadFailure.permanent(
        'untrusted reciter server refused for download',
      );
    }
    final target = await _targetFile(reciter.id, surahNumber);
    final part = File('${target.path}.part');
    final validatorFile = File('${part.path}.validator');
    final url = surahAudioUrl(reciter.server, surahNumber);
    final host = Uri.parse(url).host;
    var resumeFrom = 0;
    String? ifRange;
    if (!_hostsWithoutRange.contains(host) && await part.exists()) {
      resumeFrom = await part.length();
      if (resumeFrom > 0) {
        ifRange = await _readValidator(validatorFile);
        if (ifRange == null) {
          // A prefix with no validator cannot be proven to belong to the file
          // the host serves now, so it is not appended to: start over.
          await _discardPart(part, validatorFile);
          resumeFrom = 0;
        }
      }
    }
    await _registry.mark(
      reciter.id,
      surahNumber,
      DownloadStatus.downloading,
      resumeFrom,
      target.path,
    );
    try {
      final res = await _fetchTrustedRedirects(
        Uri.parse(url),
        cancelToken: cancelToken,
        rangeFrom: resumeFrom,
        ifRange: ifRange,
      );
      final contentType = res.headers
          .value(Headers.contentTypeHeader)
          ?.toLowerCase()
          .trim();
      if (contentType != null && contentType.contains('html')) {
        throw DownloadFailure.permanent(
          'audio response is an HTML page, not an audio stream',
        );
      }
      final status = res.statusCode ?? 0;
      final declared =
          int.tryParse(res.headers.value(Headers.contentLengthHeader) ?? '') ??
          0;
      var total = declared;
      var received = 0;
      var append = false;
      if (resumeFrom > 0) {
        if (status == 206) {
          final contentRange = res.headers.value(
            HttpHeaders.contentRangeHeader,
          );
          final start = _rangeStart(contentRange);
          if (start != resumeFrom) {
            // The host resumed somewhere else: the prefix is unusable, so
            // discard it and let the retry start over.
            await _discardPart(part, validatorFile);
            throw DownloadFailure('host returned an unexpected range start');
          }
          append = true;
          received = resumeFrom;
          final resolvedTotal = _totalFromContentRange(contentRange);
          if (resolvedTotal == null) {
            // `bytes N-M/*`: the host will not state the full size, so the
            // appended file can never be verified. Drop the prefix and let the
            // retry request the whole file, which returns a known length.
            await _discardPart(part, validatorFile);
            throw DownloadFailure('host returned a range without a total size');
          }
          total = resolvedTotal;
        } else {
          // The host ignored the Range header: remember it so the next
          // attempt does not waste a round-trip, and start from zero.
          _hostsWithoutRange.add(host);
        }
      }
      // Persist the validator before the body: if the process dies mid-body,
      // the next attempt can prove the remote did not change. A 200 means the
      // validator did not match (or a fresh start), so the old one is replaced.
      final responseValidator =
          res.headers.value(HttpHeaders.etagHeader) ??
          res.headers.value(HttpHeaders.lastModifiedHeader);
      if (responseValidator != null) {
        await validatorFile.writeAsString(responseValidator, flush: true);
      } else if (!append && await validatorFile.exists()) {
        await validatorFile.delete();
      }
      final throttle = ProgressThrottle();
      final body = res.data;
      if (body == null) throw DownloadFailure('empty audio response');
      // Positive integrity pin (P-008): when an authentic manifest covers
      // this surah, hash the whole file (a resumed prefix included) while it
      // streams, and compare before the part may be promoted.
      final expected = await _expectedEntry(reciter.id, surahNumber);
      final digestSink = expected == null ? null : _AudioDigestSink();
      final hasher = digestSink == null
          ? null
          : sha256.startChunkedConversion(digestSink);
      if (hasher != null && append) {
        await for (final prefixChunk in part.openRead()) {
          hasher.add(prefixChunk);
        }
      }
      final sink = part.openWrite(
        mode: append ? FileMode.append : FileMode.write,
      );
      try {
        await for (final chunk in body.stream) {
          received += chunk.length;
          if (received > maxAcceptedBytes(total)) {
            throw DownloadFailure.permanent(
              'audio stream exceeded its declared size',
            );
          }
          sink.add(chunk);
          hasher?.add(chunk);
          if (throttle.shouldReport(received, total)) {
            onProgress?.call(received, total);
          }
        }
        if (total > 0 && received != total) {
          throw DownloadFailure('audio body ended before its declared size');
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      if (await _startsWithTextMarkup(part)) {
        await _discardPart(part, validatorFile);
        throw DownloadFailure.permanent(
          'audio body is a text document, not audio',
        );
      }
      if (received == 0) {
        // An empty 200 body (no Content-Length, or Content-Length: 0) must
        // never promote to a zero-byte "done" file: playback would fail on
        // it instead of streaming.
        await _discardPart(part, validatorFile);
        throw DownloadFailure.permanent('audio body is empty, not audio');
      }
      if (expected != null) {
        hasher?.close();
        final digest = digestSink?.value;
        final mismatch =
            digest == null ||
            digest.toString() != expected.sha256 ||
            (expected.bytes != null && received != expected.bytes);
        if (mismatch) {
          await _discardPart(part, validatorFile);
          throw DownloadFailure.coded(
            DownloadFailureCode.integrityMismatch,
            retryable: false,
          );
        }
      }
      final promoted = await _promotePart(part, target);
      if (await validatorFile.exists()) await validatorFile.delete();
      final size = await promoted.length();
      await _registry.mark(
        reciter.id,
        surahNumber,
        DownloadStatus.done,
        size,
        promoted.path,
      );
      return promoted;
    } on Object catch (error) {
      final cancelled = cancelToken?.isCancelled ?? false;
      // A cancel discards the transfer, and a 416 means the stored prefix no
      // longer matches the resource: drop the staging file in both cases. Any
      // other failure keeps it as resume material.
      if (cancelled ||
          (error is DioException && error.response?.statusCode == 416)) {
        await _discardPart(part, validatorFile);
      }
      await _registry.mark(
        reciter.id,
        surahNumber,
        DownloadStatus.failed,
        0,
        target.path,
      );
      if (!cancelled && isOutOfSpaceError(error)) {
        throw DownloadFailure.outOfSpace();
      }
      rethrow;
    }
  }

  /// The first byte of a `Content-Range: bytes <start>-<end>/<total>` header.
  static int? _rangeStart(String? value) {
    final match = RegExp(r'bytes\s+(\d+)-').firstMatch(value ?? '');
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  /// The validator stored beside a part file, or null when there is none.
  static Future<String?> _readValidator(File file) async {
    try {
      if (!await file.exists()) return null;
      final value = (await file.readAsString()).trim();
      return value.isEmpty ? null : value;
    } on Object catch (error) {
      // An unreadable validator only costs a resume: the transfer restarts
      // from zero, which is always safe. Keep a trace so a persistently
      // unreadable sidecar is diagnosable instead of invisible.
      appLog(
        'download validator read failed',
        name: 'quran_yahdi/downloads',
        error: error.runtimeType,
      );
      return null;
    }
  }

  /// Drops a prefix and its validator together.
  static Future<void> _discardPart(File part, File validator) async {
    if (await part.exists()) await part.delete();
    if (await validator.exists()) await validator.delete();
  }

  /// The complete size of a `Content-Range: bytes <start>-<end>/<total>` header.
  static int? _totalFromContentRange(String? value) {
    final match = RegExp(r'/(\d+)\s*$').firstMatch(value ?? '');
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  /// Whether the first non-whitespace byte opens an HTML/XML/JSON document.
  ///
  /// The content-type check catches an honest captive portal; this catches a
  /// host that lies and labels its text page `audio/mpeg`. Binary payloads
  /// (even non-MP3 ones) pass: the positive MP3 check would need a pinned
  /// digest manifest, which is a separate owner decision.
  static Future<bool> _startsWithTextMarkup(File file) async {
    final handle = await file.open();
    try {
      final head = await handle.read(64);
      for (final byte in head) {
        if (byte == 0x20 || byte == 0x09 || byte == 0x0A || byte == 0x0D) {
          continue;
        }
        // '<' HTML/XML, '{' or '[' JSON.
        return byte == 0x3C || byte == 0x7B || byte == 0x5B;
      }
      return false;
    } finally {
      await handle.close();
    }
  }

  /// Moves [part] onto [target] without discarding the previous target until
  /// the new file is in place. A rename that cannot replace an existing
  /// target (Windows) parks the old file at `<target>.bak` and restores it if
  /// the swap fails.
  Future<File> _promotePart(File part, File target) async {
    final backup = File('${target.path}.bak');
    File? promoted;
    try {
      promoted = await part.rename(target.path);
    } on FileSystemException {
      if (!await target.exists()) rethrow;
    }
    if (promoted != null) {
      if (await backup.exists()) await backup.delete();
      return promoted;
    }
    if (await backup.exists()) await backup.delete();
    await target.rename(backup.path);
    File? swapped;
    try {
      swapped = await part.rename(target.path);
    } on Object {
      try {
        if (!await target.exists() && await backup.exists()) {
          await backup.rename(target.path);
        }
      } on Object catch (error) {
        // The recovery rename failed; the ORIGINAL promote failure is the
        // one worth reporting, but keep a trace of the recovery attempt.
        appLog(
          'download promote recovery failed',
          name: 'quran_yahdi/downloads',
          error: error.runtimeType,
        );
      }
      rethrow;
    }
    if (await backup.exists()) await backup.delete();
    return swapped;
  }

  /// True when the surah finished downloading for that reciter.
  Future<bool> isDownloaded(String rowId, int surahNumber) =>
      _registry.isDownloaded(rowId, surahNumber);

  /// Path of the downloaded file, or null when it is not downloaded.
  Future<String?> downloadedPath(String rowId, int surahNumber) =>
      _registry.downloadedPath(rowId, surahNumber);

  /// Deletes the downloaded file and forgets the download row.
  Future<void> removeDownload(String rowId, int surahNumber) =>
      _registry.forget(rowId, surahNumber);

  /// All completed-download rows (used by the queue cubit on startup).
  Future<List<Download>> listDone() => _registry.listDone();
}
