import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/core/utils/canonical_json.dart';
import 'package:quran_yahdi/features/recitation/data/reciter_repository.dart';

import 'support/test_db.dart';

// P-009: when a catalog public key is configured, the reciter catalog must
// carry a valid Ed25519 signature over itself (the version-policy pattern).
// Without a key the unsigned upstream payload keeps the historical
// allowlist + sanity-floor behaviour.

Map<String, dynamic> _catalogPayload() => {
  'reciters': [
    {
      'id': 51,
      'name': 'عبدالباسط عبدالصمد',
      'letter': 'ع',
      'moshaf': [
        {
          'id': 53,
          'name': 'حفص عن عاصم - مرتل',
          'server': 'https://server11.mp3quran.net/basit/',
          'surah_total': 114,
          'surah_list': '1,2,3',
        },
      ],
    },
  ],
};

Future<String> _sign(Map<String, dynamic> payload, KeyPair keyPair) async {
  final signature = await Ed25519().sign(
    utf8.encode(canonicalJson(payload)),
    keyPair: keyPair,
  );
  return base64Encode(signature.bytes);
}

void main() {
  late AppDatabase db;
  late HttpServer server;

  setUp(() {
    db = newTestDb();
  });

  tearDown(() async {
    await server.close(force: true);
  });

  Future<String> serveJson(String body) async {
    server = await HttpServer.bind('127.0.0.1', 0);
    server.listen((req) {
      req.response.headers.contentType = ContentType.json;
      req.response.write(body);
      req.response.close();
    });
    return 'http://127.0.0.1:${server.port}/reciters.json';
  }

  test('a validly signed catalog refreshes when a key is configured', () async {
    final keyPair = await Ed25519().newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    final payload = _catalogPayload();
    payload['signature'] = await _sign(payload, keyPair);
    final url = await serveJson(jsonEncode(payload));

    final repo = ReciterRepository(
      db,
      client: Dio(),
      apiEndpointOverride: url,
      catalogPublicKeyB64: base64Encode(publicKey.bytes),
    );
    await repo.refreshFromApi();

    final rows = await db.select(db.reciters).get();
    expect(rows, hasLength(1));
    expect(rows.single.server, 'https://server11.mp3quran.net/basit/');
  });

  test('a tampered catalog is rejected before any row is written', () async {
    final keyPair = await Ed25519().newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    final payload = _catalogPayload();
    payload['signature'] = await _sign(payload, keyPair);
    // Tamper after signing: repoint the audio server at a foreign host.
    final reciters = payload['reciters']! as List;
    final firstReciter = reciters.first as Map<String, dynamic>;
    final moshafs = firstReciter['moshaf']! as List;
    (moshafs.first as Map<String, dynamic>)['server'] =
        'https://evil.example/x/';
    final url = await serveJson(jsonEncode(payload));

    final repo = ReciterRepository(
      db,
      client: Dio(),
      apiEndpointOverride: url,
      catalogPublicKeyB64: base64Encode(publicKey.bytes),
    );
    await expectLater(repo.refreshFromApi(), throwsStateError);
    expect(await db.select(db.reciters).get(), isEmpty);
  });

  test('an unsigned catalog is rejected when a key is configured', () async {
    final keyPair = await Ed25519().newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    final url = await serveJson(jsonEncode(_catalogPayload()));

    final repo = ReciterRepository(
      db,
      client: Dio(),
      apiEndpointOverride: url,
      catalogPublicKeyB64: base64Encode(publicKey.bytes),
    );
    await expectLater(repo.refreshFromApi(), throwsStateError);
    expect(await db.select(db.reciters).get(), isEmpty);
  });

  test(
    'without a key the unsigned catalog keeps the legacy behaviour',
    () async {
      final payload = _catalogPayload();
      payload['signature'] = 'not-a-real-signature';
      final url = await serveJson(jsonEncode(payload));

      final repo = ReciterRepository(
        db,
        client: Dio(),
        apiEndpointOverride: url,
      );
      await repo.refreshFromApi();

      expect(await db.select(db.reciters).get(), hasLength(1));
    },
  );
}
