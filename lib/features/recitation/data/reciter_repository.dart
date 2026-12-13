import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/settings_store.dart';
import '../../../core/db/sql_batching.dart';
import '../../../core/utils/signed_document.dart';
import '../domain/reciter_info.dart';
import 'recitation_keys.dart';
import 'reciter_info_source.dart';
import 'reciter_mapping.dart';
import 'reciter_source.dart';
import 'surah_name_source.dart';

/// Featured reciters pinned by PM from the verified 2026-10-15 mp3quran dump
/// (all حفص مرتل, 114 surahs each). Never extend without a PM grant.
const List<int> featuredReciterIds = <int>[51, 123, 118, 92, 102, 54, 30, 4, 5];

/// File name the surah audio is stored under.
String surahAudioFileName(int surahNumber) =>
    '${surahNumber.toString().padLeft(3, '0')}.mp3';

/// Full download URL of a surah audio on [server].
String surahAudioUrl(String server, int surahNumber) {
  final base = server.endsWith('/') ? server : '$server/';
  return '$base${surahAudioFileName(surahNumber)}';
}

/// Parses the comma-separated surah list of a moshaf.
List<int> parseSurahList(String csv) => csv
    .split(',')
    .map((part) => int.tryParse(part.trim()))
    .whereType<int>()
    .toList();

/// Sorts reciters by featured order, then by name.
List<ReciterRow> sortReciters(List<ReciterRow> input) {
  var featuredRank = 0;
  final ranks = <int, int>{};
  for (final id in featuredReciterIds) {
    ranks[id] = featuredRank;
    featuredRank += 1;
  }
  int rankOf(ReciterRow row) {
    final leadingId = int.tryParse(row.id.split(reciterRowSeparator).first);
    final featured = leadingId == null ? null : ranks[leadingId];
    return featured ?? featuredReciterIds.length;
  }

  // Ranks are computed once per row: the comparator runs O(n log n) times,
  // and splitting ids inside it is pure waste.
  final ranksById = {for (final row in input) row.id: rankOf(row)};
  final fallbackRank = featuredReciterIds.length;
  final sorted = [...input]
    ..sort((a, b) {
      final byFeature = (ranksById[a.id] ?? fallbackRank).compareTo(
        ranksById[b.id] ?? fallbackRank,
      );
      if (byFeature != 0) return byFeature;
      final byName = a.reciterName.compareTo(b.reciterName);
      if (byName != 0) return byName;
      return a.id.compareTo(b.id);
    });
  return sorted;
}

/// True when the row belongs to a featured reciter.
bool isFeaturedReciterRow(ReciterRow row) {
  final leadingId = int.tryParse(row.id.split(reciterRowSeparator).first);
  return leadingId != null && featuredReciterIds.contains(leadingId);
}

/// The mp3quran API is the only writer of `server` values and its audio
/// hosts live on mp3quran.net; anything else (http, foreign host, malformed)
/// is dropped at parse time so it can never be streamed or downloaded.
bool isTrustedAudioServer(String server) {
  final uri = Uri.tryParse(server);
  return uri != null &&
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      (uri.host == 'mp3quran.net' || uri.host.endsWith('.mp3quran.net'));
}

/// The production reciter-catalog endpoint (the mp3quran API).
const recitersApiEndpoint = 'https://mp3quran.net/api/v3/reciters?language=ar';

/// The catalog endpoint for this build, mirroring the version-policy URL
/// pattern (`QURAN_VERSION_POLICY_URL`): overridable for tests and staging
/// via `--dart-define=QURAN_RECITERS_API_URL=https://...`, and force-disabled
/// with `off` (an empty endpoint makes the refresh fail open at boot).
String recitersApiUrl() {
  const override = String.fromEnvironment('QURAN_RECITERS_API_URL');
  if (override == 'off') return '';
  if (override.isEmpty) return recitersApiEndpoint;
  // An override must not downgrade the transport: the catalog decides which
  // audio hosts the app trusts, so a plaintext endpoint is refused.
  return Uri.tryParse(override)?.scheme == 'https' ? override : '';
}

const selectedMoshafKey = 'selected_moshaf_row';

/// Keeps the reciter catalog in sync with the remote API and the local database.
class ReciterRepository
    implements ReciterSource, ReciterInfoSource, SurahNameSource {
  ReciterRepository(
    this._db, {
    Dio? client,
    String? apiEndpointOverride,
    Duration? catalogTimeout,
    String? catalogPublicKeyB64,
  }) : _client = client ?? Dio(),
       _endpoint = apiEndpointOverride ?? recitersApiUrl(),
       _catalogTimeout = catalogTimeout ?? const Duration(seconds: 20),
       _catalogPublicKeyB64 =
           catalogPublicKeyB64 ?? catalogPublicKeyFromEnvironment;

  /// The compile-time Ed25519 public key a signed catalog must verify
  /// against (`--dart-define=QURAN_RECITERS_CATALOG_PUBLIC_KEY=...`), P-009.
  /// Empty until the catalog publisher signs payloads: the refresh then
  /// keeps today's allowlist + sanity-floor behaviour. With a key configured,
  /// an unsigned or badly-signed payload is rejected outright.
  static const String catalogPublicKeyFromEnvironment = String.fromEnvironment(
    'QURAN_RECITERS_CATALOG_PUBLIC_KEY',
  );

  final AppDatabase _db;

  late final SettingsStore _settings = SettingsStore(_db);
  final Dio _client;
  final String _endpoint;
  final String _catalogPublicKeyB64;

  /// Caps for the unsigned upstream strings (names and the surah CSV).
  static const int _maxNameLength = 120;
  static const int _maxSurahListLength = 4096;

  /// Catalog refresh budget; a hung API must not block the reciter list.
  final Duration _catalogTimeout;

  /// Single-flight gate: a first-run boot warm-up and the reciters screen can
  /// request the catalog at the same time; both must share one HTTP request
  /// and one table rewrite.
  Future<void>? _refreshInFlight;

  /// Parses the catalog payload on a worker isolate.
  ///
  /// It is STATIC on purpose: a closure created inside an instance method
  /// captures the receiver - and this repository holds the http client,
  /// which is not sendable to another isolate.
  static Future<Object?> _decodePayloadOnWorker(String body) =>
      Isolate.run<Object?>(() => jsonDecode(body));

  /// Refreshes the reciter catalog from the mp3quran API.
  ///
  /// The payload is deliberately NOT hash-pinned: upstream mutates the
  /// catalog (reciters and moshafs are added over time), so a full-payload
  /// sha256 pin would break the app on every upstream edit. What protects
  /// the app instead: (1) every `server` that survives parsing passes the
  /// [isTrustedAudioServer] allowlist before a row is written, and (2) the
  /// payload must clear the sanity floor below - a tampered or truncated
  /// response is rejected (the caller surfaces the localized error) instead
  /// of replacing the cached list with an empty one.
  @override
  Future<void> refreshFromApi() {
    final inFlight = _refreshInFlight;
    if (inFlight != null) return inFlight;
    final future = _refreshFromApi();
    _refreshInFlight = future;
    future.whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    }).ignore();
    return future;
  }

  Future<void> _refreshFromApi() async {
    final res = await _client
        .get<String>(
          _endpoint,
          // Keep the payload a STRING: the worker isolate owns the JSON
          // decode. A non-2xx is returned, not thrown: the status check
          // below owns the message, as it did with package:http.
          options: Options(
            responseType: ResponseType.plain,
            validateStatus: (_) => true,
          ),
        )
        // A hung host surfaces as the documented TimeoutException, not an
        // opaque transport wrapper.
        .timeout(_catalogTimeout);
    if (res.statusCode != 200) {
      throw StateError('mp3quran HTTP ${res.statusCode}');
    }
    final body = res.data;
    if (body == null) {
      throw StateError('mp3quran returned an empty body');
    }
    // The payload holds hundreds of reciters: the JSON decode runs on a
    // worker isolate so the UI isolate never parses it. Everything that
    // follows - the host allowlist and the sanity floor - still runs here,
    // on the PARSED rows.
    final data = await _decodePayloadOnWorker(body);
    if (data is! Map<String, dynamic>) {
      throw StateError('mp3quran payload is not a JSON object');
    }
    // P-009: when a catalog public key is configured, the payload must carry
    // a valid Ed25519 signature over itself (the version-policy pattern);
    // a tampered catalog is rejected before any row is parsed or written.
    // Without a key the upstream payload is unsigned and the allowlist plus
    // sanity floor below remain the gate, exactly as before.
    if (_catalogPublicKeyB64.isNotEmpty) {
      final signature = data['signature'];
      final authentic =
          signature is String &&
          await verifySignedDocument(
            publicKeyB64: _catalogPublicKeyB64,
            signature: signature,
            document: data,
          );
      if (!authentic) {
        throw StateError('mp3quran catalog signature rejected');
      }
    }
    final reciters = data['reciters'];
    if (reciters is! List) {
      throw StateError('mp3quran payload is missing the reciters list');
    }
    final rows = <RecitersCompanion>[];
    var featuredPresent = false;
    for (final reciter in reciters) {
      if (reciter is! Map<String, dynamic>) continue;
      final reciterId = reciter['id'];
      if (reciterId is! num) continue;
      final reciterName = reciter['name'];
      final moshafs = reciter['moshaf'];
      if (moshafs is! List) continue;
      for (final moshaf in moshafs) {
        if (moshaf is! Map<String, dynamic>) continue;
        final moshafId = moshaf['id'];
        if (moshafId is! num) continue;
        final server = moshaf['server'];
        // The allowlist is the only gate a `server` passes: a foreign host
        // is rejected here, so it is never stored and never streamed.
        if (server is! String || !isTrustedAudioServer(server)) continue;
        final moshafName = moshaf['name'];
        final surahList = moshaf['surah_list'];
        final surahTotal = moshaf['surah_total'];
        final reciterIdInt = reciterId.toInt();
        if (featuredReciterIds.contains(reciterIdInt)) featuredPresent = true;
        rows.add(
          RecitersCompanion.insert(
            id: '$reciterIdInt$reciterRowSeparator${moshafId.toInt()}',
            reciterName: reciterName is String
                ? _capped(reciterName, _maxNameLength)
                : '',
            moshafName: moshafName is String
                ? _capped(moshafName, _maxNameLength)
                : '',
            server: server,
            surahList: surahList is String
                ? _capped(surahList, _maxSurahListLength)
                : '',
            surahTotal: surahTotal is num ? surahTotal.toInt() : 0,
          ),
        );
      }
    }
    // Sanity floor: the payload must yield at least one trusted row and
    // keep a pinned featured reciter, otherwise a tampered or truncated
    // response would leave the app with an empty reciter list.
    if (rows.isEmpty || !featuredPresent) {
      throw StateError(
        'mp3quran payload failed the sanity floor: ${rows.length} trusted rows, featured=$featuredPresent',
      );
    }
    // Merge-only: the catalog may grow but an existing row is never rewritten.
    // The API is unsigned, so a tampered payload must not be able to rename a
    // reciter or repoint an already-validated server; new ids still arrive
    // with their servers checked by the allowlist above.
    await _db.transaction(() async {
      final existing = await _db.select(_db.reciters).get();
      final known = {for (final row in existing) row.id};
      final fresh = [
        for (final row in rows)
          if (!known.contains(row.id.value)) row,
      ];
      if (fresh.isEmpty) return;
      await _db.batch((b) => b.insertAll(_db.reciters, fresh));
    });
  }

  /// Keeps an untrusted upstream string from growing without bound.
  static String _capped(String value, int max) =>
      value.length <= max ? value : value.substring(0, max);

  @override
  Stream<List<ReciterRow>> watchAll() => _db.select(_db.reciters).watch();

  /// First-run warm-up: fetches the catalog only when the table is empty.
  ///
  /// The reader's play button resolves its reciter from this table; without a
  /// warm-up it stays empty until the user opens the recitations screen, and
  /// the first play attempt fails with "no reciters". Returns true when a
  /// fetch ran. Failures propagate; the boot hook is fail-open.
  Future<bool> ensureCatalog() async {
    final rows = await watchAll().first;
    if (rows.isNotEmpty) return false;
    await refreshFromApi();
    return true;
  }

  /// The selected reciter, or the first featured one when nothing is picked.
  /// The repository is the mapping boundary: rows become entities here.
  @override
  Future<ReciterInfo?> defaultReciter() async {
    final selectedId = await loadSelectedMoshaf();
    if (selectedId != null) {
      final selected = await byId(selectedId);
      if (selected != null) return selected.toInfo();
    }
    final all = sortReciters(await watchAll().first);
    if (all.isEmpty) return null;
    return all.first.toInfo();
  }

  @override
  Future<ReciterRow?> byId(String rowId) => (_db.select(
    _db.reciters,
  )..where((r) => r.id.equals(rowId))).getSingleOrNull();

  /// Reciters for [rowIds] in one query, keyed by row id.
  ///
  /// Avoids the per-id lookup loop when a caller needs several reciters (e.g.
  /// resolving a download list). Unknown ids are simply absent from the map.
  Future<Map<String, ReciterRow>> byIds(Set<String> rowIds) async {
    if (rowIds.isEmpty) return const <String, ReciterRow>{};
    // One isIn(...) variable per id is unbounded (a downloads list has no
    // LIMIT). Split below SQLite's host-parameter ceiling and merge; the map
    // is keyed by id, so batch boundaries cannot change the result.
    final result = <String, ReciterRow>{};
    for (final batch in sqlBatches(rowIds.toList())) {
      final rows = await (_db.select(
        _db.reciters,
      )..where((r) => r.id.isIn(batch))).get();
      for (final r in rows) {
        result[r.id] = r;
      }
    }
    return result;
  }

  @override
  Future<void> selectMoshaf(String rowId) =>
      _settings.write(selectedMoshafKey, rowId);

  @override
  Future<String?> loadSelectedMoshaf() => _settings.read(selectedMoshafKey);

  @override
  Future<Map<int, String>> surahNamesFor(List<int> surahIds) async {
    if (surahIds.isEmpty) return {};
    final result = <int, String>{};
    for (final batch in sqlBatches(surahIds)) {
      final rows = await (_db.select(
        _db.surahs,
      )..where((s) => s.id.isIn(batch))).get();
      for (final s in rows) {
        result[s.id] = s.nameAr;
      }
    }
    return result;
  }

  /// Opening-ayah teasers for the reciter's surah rows (W2a plan T6 shape),
  /// keyed by surah id from the bundled ayahs table.
  ///
  /// Uses the plain-Arabic `text_imlaei` column, not the HafsSmart glyph run:
  /// the teaser is rendered in the UI face, and the glyph run's private-use
  /// codepoints have no glyph there (they came out as tofu).
  @override
  Future<Map<int, String>> ayahTeasersFor(List<int> surahIds) async {
    if (surahIds.isEmpty) return {};
    final result = <int, String>{};
    for (final batch in sqlBatches(surahIds)) {
      final rows = await (_db.select(
        _db.ayahs,
      )..where((a) => a.surahId.isIn(batch) & a.numberInSurah.equals(1))).get();
      for (final a in rows) {
        result[a.surahId] = a.textImlaei;
      }
    }
    return result;
  }
}
