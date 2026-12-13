import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/core/domain/version_policy.dart';
import 'package:quran_yahdi/features/update/data/version_policy_service.dart';

import 'support/test_db.dart';

class _JsonAdapter implements HttpClientAdapter {
  _JsonAdapter(this.body);

  final String body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    body,
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

void main() {
  group('VersionPolicy.fromJson hardening', () {
    test('non-string version fields return null instead of throwing', () {
      expect(
        VersionPolicy.fromJson({'min_supported': 5, 'latest': '1.0.0'}),
        isNull,
      );
      expect(
        VersionPolicy.fromJson({'min_supported': '1.0.0', 'latest': true}),
        isNull,
      );
    });

    test('a non-string expires_at is dropped, not thrown on', () {
      final policy = VersionPolicy.fromJson({
        'min_supported': '1.0.0',
        'latest': '1.0.1',
        'expires_at': 42,
      });
      expect(policy, isNotNull);
      expect(policy!.expiresAt, isNull);
    });
  });

  test(
    'live fetch succeeds when the server answers application/json',
    () async {
      final db = newTestDb();
      addTearDown(db.close);
      final body = jsonEncode({
        'min_supported': '1.0.0',
        'latest': '1.0.0',
        'expires_at': '2027-01-31T00:00:00Z',
      });
      final service = VersionPolicyService(
        db: db,
        client: Dio()..httpClientAdapter = _JsonAdapter(body),
        publicKeyB64: '',
        isRelease: false,
      );

      final policy = await service.fetch();
      expect(policy, isNotNull);
      expect(policy!.latest.toString(), '1.0.0');
    },
  );
}
