import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/features/asma/data/asma_repository.dart';

// P-021 boundary pinning for the asma repository: empty input, sort order,
// cache single-flight and the failure-retry edge.

Map<String, dynamic> _row(int n) => {
  'n': n,
  'nameAr': 'الاسم$n',
  'nameEn': 'Name$n',
  'meaningAr': 'معنى$n',
  'meaningEn': 'Meaning$n',
};

void main() {
  test('an empty bundled catalog yields an empty list', () async {
    final repo = AsmaRepository(loader: () async => <Map<String, dynamic>>[]);

    expect(await repo.names(), isEmpty);
  });

  test('unsorted rows come back ordered by n, fields intact', () async {
    final repo = AsmaRepository(
      loader: () async => [_row(3), _row(1), _row(2)],
    );

    final names = await repo.names();

    expect([for (final name in names) name.n], [1, 2, 3]);
    expect(names.first.nameAr, 'الاسم1');
    expect(names.last.meaningEn, 'Meaning3');
  });

  test('the loader runs once across repeated and concurrent calls', () async {
    var calls = 0;
    final repo = AsmaRepository(
      loader: () async {
        calls++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return [_row(1)];
      },
    );

    final results = await Future.wait([
      repo.names(),
      repo.names(),
      repo.names(),
    ]);
    await repo.names();

    expect(calls, 1);
    expect(results.every((names) => names.single.n == 1), isTrue);
  });

  test('a loader failure propagates and the next call retries', () async {
    var calls = 0;
    final repo = AsmaRepository(
      loader: () async {
        calls++;
        if (calls == 1) throw StateError('asset missing');
        return [_row(1)];
      },
    );

    await expectLater(repo.names(), throwsStateError);
    final names = await repo.names();

    expect(calls, 2);
    expect(names.single.n, 1);
    // The recovery is cached from then on.
    await repo.names();
    expect(calls, 2);
  });
}
