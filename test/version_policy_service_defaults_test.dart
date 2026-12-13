import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/features/update/data/version_policy_service.dart';

import 'support/test_db.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.body, {this.statusCode = 200});

  final String body;
  final int statusCode;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(body, statusCode);

  @override
  void close({bool force = false}) {}
}

String _policyBody(String latest) => jsonEncode({
  'min_supported': '1.0.0',
  'latest': latest,
});

void main() {
  final fixedNow = DateTime.utc(2026, 6, 1);

  VersionPolicyService service(
    HttpClientAdapter adapter, {
    required DateTime Function() clock,
  }) {
    final db = newTestDb();
    return VersionPolicyService(
      db: db,
      client: Dio()..httpClientAdapter = adapter,
      clock: clock,
      publicKeyB64: '',
      isRelease: false,
    );
  }

  test('the default constructor builds its own timed client', () async {
    final db = newTestDb();
    final svc = VersionPolicyService(
      db: db,
      clock: () => fixedNow,
      publicKeyB64: '',
      isRelease: false,
    );

    // An empty cache reads back as null; constructing the service must not
    // touch the network.
    expect(await svc.read(), isNull);
  });

  test('an empty 204 answer falls back to a fresh cached policy', () async {
    final svc = service(_Adapter('', statusCode: 204), clock: () => fixedNow);
    await svc.write(_policyBody('1.0.7'));

    final policy = await svc.fetch();

    expect(policy, isNotNull);
    expect(policy!.latest.toString(), '1.0.7');
  });

  test('a cache write failure never loses the live verdict', () async {
    final db = newTestDb();
    final svc = VersionPolicyService(
      db: db,
      client: Dio()..httpClientAdapter = _Adapter(_policyBody('1.0.9')),
      clock: () => fixedNow,
      publicKeyB64: '',
      isRelease: false,
    );
    await db.customStatement('DROP TABLE settings_table');

    final policy = await svc.fetch();

    expect(policy, isNotNull);
    expect(policy!.latest.toString(), '1.0.9');
  });
}
