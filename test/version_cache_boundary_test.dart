import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/settings_store.dart';
import 'package:quran_yahdi/core/utils/canonical_json.dart';
import 'package:quran_yahdi/features/update/data/version_ack_store.dart';
import 'package:quran_yahdi/features/update/data/version_policy_service.dart';

import 'support/test_db.dart';

// P-021 boundary pinning for the version-policy cache and ack store: the
// exact cache-age and expiry instants where a cached policy stops counting.

class _FailingAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString('not found', 404);

  @override
  void close({bool force = false}) {}
}

Future<String> _signedBody(SimpleKeyPair pair) async {
  const document = {
    'min_supported': '1.0.0',
    'latest': '1.0.1',
    'expires_at': '2027-01-31T00:00:00Z',
  };
  final signature = await Ed25519().sign(
    utf8.encode(canonicalJson(document)),
    keyPair: pair,
  );
  return jsonEncode({...document, 'signature': base64Encode(signature.bytes)});
}

void main() {
  group('cache age boundary', () {
    test(
      'a cache exactly maxCacheAge old still serves; older does not',
      () async {
        final db = newTestDb();
        addTearDown(db.close);
        final pair = await Ed25519().newKeyPair();
        final publicKey = await pair.extractPublicKey();
        final body = await _signedBody(pair);
        final writtenAt = DateTime.utc(2026, 1, 1);
        const maxAge = Duration(days: 30);

        final writer = VersionPolicyService(
          db: db,
          client: Dio()..httpClientAdapter = _FailingAdapter(),
          clock: () => writtenAt,
          publicKeyB64: base64Encode(publicKey.bytes),
        );
        await writer.write(body);

        VersionPolicyService readerAt(DateTime now) => VersionPolicyService(
          db: db,
          client: Dio()..httpClientAdapter = _FailingAdapter(),
          clock: () => now,
          publicKeyB64: base64Encode(publicKey.bytes),
          maxCacheAge: maxAge,
        );

        expect(
          await readerAt(writtenAt.add(maxAge)).fetch(),
          isNotNull,
          reason: 'exactly at the age bound the cache is still fresh',
        );
        expect(
          await readerAt(
            writtenAt.add(maxAge).add(const Duration(milliseconds: 1)),
          ).fetch(),
          isNull,
          reason: 'one millisecond past the bound the cache is stale',
        );
      },
    );

    test('a cache with no timestamp is treated as stale', () async {
      final db = newTestDb();
      addTearDown(db.close);
      final pair = await Ed25519().newKeyPair();
      final publicKey = await pair.extractPublicKey();
      final body = await _signedBody(pair);
      final service = VersionPolicyService(
        db: db,
        client: Dio()..httpClientAdapter = _FailingAdapter(),
        clock: () => DateTime.utc(2026, 6, 1),
        publicKeyB64: base64Encode(publicKey.bytes),
      );

      // Seed the raw cache row without its timestamp sibling, the way a
      // pre-timestamp build would have left it.
      await SettingsStore(db).write(versionPolicyCacheKey, body);

      expect(await service.fetch(), isNull);
    });
  });

  group('ack store boundary', () {
    test('round-trips, overwrites, and starts empty', () async {
      final db = newTestDb();
      addTearDown(db.close);
      final store = DriftVersionAckStore(db);

      expect(await store.read(), isNull);
      await store.write('1.0.1');
      expect(await store.read(), '1.0.1');
      await store.write('1.0.2');
      expect(await store.read(), '1.0.2');
    });
  });
}
