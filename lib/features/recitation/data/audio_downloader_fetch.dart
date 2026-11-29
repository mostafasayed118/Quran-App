part of 'audio_downloader.dart';

extension AudioDownloaderFetch on AudioDownloader {
  Future<File> _targetFile(String rowId, int surahNumber) async {
    final rootDir = await _root();
    final folder = Directory(
      '${rootDir.path}${Platform.pathSeparator}${AudioDownloader.audioFolderName}${Platform.pathSeparator}$rowId',
    );
    await folder.create(recursive: true);
    return File(
      '${folder.path}${Platform.pathSeparator}${surahAudioFileName(surahNumber)}',
    );
  }

  /// Fetches [start] while following at most [maxRedirectHops] redirects
  /// manually: a compromised CDN must not steer the download to `http://` or
  /// a foreign host. Returns the final (2xx) streaming response.
  Future<Response<ResponseBody>> _fetchTrustedRedirects(
    Uri start, {
    CancelToken? cancelToken,
    int rangeFrom = 0,
    String? ifRange,
  }) async {
    return followTrustedRedirects(
      dio: _dio,
      start: start,
      maxHops: AudioDownloader.maxRedirectHops,
      devLogName: 'quran_yahdi/recitation',
      cancelToken: cancelToken,
      // Re-sent on every hop on purpose: a CDN redirect must not silently
      // turn a resume into a full download. `If-Range` carries the validator
      // of the bytes already stored, so a host whose file changed answers 200
      // with the whole file instead of 206 over a stale prefix.
      headers: rangeFrom > 0
          ? <String, Object>{
              HttpHeaders.rangeHeader: 'bytes=$rangeFrom-',
              HttpHeaders.ifRangeHeader: ?ifRange,
            }
          : null,
      resolveNext: (current, location) {
        final next = current.resolve(location);
        if (next.scheme != 'https') {
          throw DownloadFailure.permanent(
            'audio redirect to unsupported scheme "${next.scheme}"',
          );
        }
        // Reuses the catalog allowlist (https + mp3quran.net) — one rule, one
        // place: a host that cannot be a reciter server cannot serve bytes.
        if (!isTrustedAudioServer(next.toString())) {
          throw DownloadFailure.permanent(
            'audio redirect to untrusted host ${next.host}',
          );
        }
        return next;
      },
      failure: (message) => DownloadFailure.permanent('audio $message'),
    );
  }
}
