import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/features/asma/data/asma_repository.dart';
import 'package:quran_yahdi/features/asma/domain/asma_models.dart';
import 'package:quran_yahdi/features/asma/presentation/asma_cubit.dart';
import 'package:quran_yahdi/features/asma/presentation/asma_state.dart';

// P-021 boundary pinning for the asma cubit: selection at the edges of the
// load lifecycle (before start, after failure, clearing).

AsmaRepository _repo(Future<List<AsmaName>> Function() load) => AsmaRepository(
  loader: () async => (await load())
      .map(
        (name) => {
          'n': name.n,
          'nameAr': name.nameAr,
          'nameEn': name.nameEn,
          'meaningAr': name.meaningAr,
          'meaningEn': name.meaningEn,
        },
      )
      .toList(),
);

const _one = AsmaName(
  n: 1,
  nameAr: 'الرحمن',
  nameEn: 'Ar-Rahman',
  meaningAr: 'ذو الرحمة',
  meaningEn: 'The Most Gracious',
);
const _two = AsmaName(
  n: 2,
  nameAr: 'الرحيم',
  nameEn: 'Ar-Rahim',
  meaningAr: 'الرحيم بعباده',
  meaningEn: 'The Most Merciful',
);

void main() {
  test('select before start is a no-op in the loading state', () async {
    final cubit = AsmaCubit(repository: _repo(() async => [_one]));
    addTearDown(cubit.close);

    cubit.select(_one);

    expect(cubit.state, isA<AsmaLoading>());
  });

  test('selecting then clearing keeps the loaded names', () async {
    final cubit = AsmaCubit(repository: _repo(() async => [_one, _two]));
    addTearDown(cubit.close);
    await cubit.start();

    cubit.select(_two);
    var ready = cubit.state as AsmaReady;
    expect(ready.selected, _two);
    expect(ready.names, hasLength(2));

    cubit.select(null);
    ready = cubit.state as AsmaReady;
    expect(ready.selected, isNull);
    expect(ready.names, hasLength(2));
  });

  test('select after a failed load is a no-op', () async {
    final cubit = AsmaCubit(
      repository: _repo(() async => throw StateError('boom')),
    );
    addTearDown(cubit.close);
    await cubit.start();
    expect(cubit.state, isA<AsmaFailed>());

    cubit.select(_one);

    expect(cubit.state, isA<AsmaFailed>());
  });

  test('a failed load followed by a successful reload recovers', () async {
    var attempts = 0;
    final cubit = AsmaCubit(
      repository: _repo(() async {
        attempts++;
        if (attempts == 1) throw StateError('boom');
        return [_one];
      }),
    );
    addTearDown(cubit.close);

    await cubit.start();
    expect(cubit.state, isA<AsmaFailed>());

    await cubit.load();
    final ready = cubit.state as AsmaReady;
    expect(ready.names.single.n, 1);
  });

  test('an empty catalog loads as ready-empty, not failed', () async {
    final cubit = AsmaCubit(repository: _repo(() async => []));
    addTearDown(cubit.close);

    await cubit.start();

    final ready = cubit.state as AsmaReady;
    expect(ready.names, isEmpty);
  });
}
