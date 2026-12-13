import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_yahdi/features/update/data/version_policy_service.dart';

import 'support/test_db.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.body, {this.statusCode = 200, this.error});

  final String body;
  final int statusCode;
  final Object? error;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final e = error;
    if (e != null) throw e;
    return ResponseBody.fromString(body, statusCode);
  }

  @override
  void close({bool force = false}) {}
}

String _policyBody({String latest = '1.0.1', String? expiresAt}) => jsonEncode({
  'min_supported': '1.0.0',
  'latest': latest,
  'expires_at': ?expiresAt,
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

  test('the default endpoint names the production policy document', () {
    expect(versionPolicyUrl(), productionVersionPolicyUrl);
    expect(
      productionVersionPolicyUrl,
      'https://quranyahdi.pages.dev/version.json',
    );
  });

  test('a non-200 answer falls back to a fresh cached policy', () async {
    final svc = service(
      _Adapter('server error', statusCode: 503),
      clock: () => fixedNow,
    );
    await svc.write(_policyBody(latest: '1.0.9'));

    final policy = await svc.fetch();
    expect(policy, isNotNull);
    expect(policy!.latest.toString(), '1.0.9');
  });

  test('an oversized answer falls back to the cache', () async {
    final svc = service(
      _Adapter('x' * (VersionPolicyService.maxPolicyBytes + 1)),
      clock: () => fixedNow,
    );
    await svc.write(_policyBody(latest: '1.0.8'));

    final policy = await svc.fetch();
    expect(policy, isNotNull);
    expect(policy!.latest.toString(), '1.0.8');
  });

  test('an expired live policy enforces nothing', () async {
    final svc = service(
      _Adapter(
        _policyBody(latest: '9.9.9', expiresAt: '2026-01-01T00:00:00Z'),
      ),
      clock: () => fixedNow,
    );

    expect(await svc.fetch(), isNull);
  });

  test('a corrupt cache entry fails open to null, never throws', () async {
    final svc = service(
      _Adapter('offline', statusCode: 500),
      clock: () => fixedNow,
    );
    await svc.write('this is not json');

    expect(await svc.fetch(), isNull);
  });

  test('a malformed live document with no cache yields null', () async {
    final svc = service(_Adapter('{"nope": true}'), clock: () => fixedNow);

    expect(await svc.fetch(), isNull);
  });

  test('a transport failure with no cache yields null', () async {
    final svc = service(
      _Adapter('', error: StateError('socket closed')),
      clock: () => fixedNow,
    );

    expect(await svc.fetch(), isNull);
  });
}
