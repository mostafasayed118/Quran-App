import 'package:drift/drift.dart' show QueryExecutor, QueryInterceptor;
import 'package:drift/native.dart';
import 'package:drift/src/runtime/executor/interceptor.dart'
    show ApplyInterceptor;
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/db/app_database.dart';
import 'package:quran_yahdi/features/library/data/hadith_store.dart';

/// Fails the first hadith index CREATE, then delegates everything.
class _FailFirstCreate extends QueryInterceptor {
  var _failed = false;

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    if (!_failed &&
        statement.contains('CREATE TABLE IF NOT EXISTS hadith_entries')) {
      _failed = true;
      throw StateError('injected transient failure');
    }
    return executor.runCustom(statement, args);
  }
}

void main() {
  test('a failed table creation is retried on the next call', () async {
    final db = AppDatabase.test(
      NativeDatabase.memory().interceptWith(_FailFirstCreate()),
    );
    addTearDown(db.close);
    final store = HadithStore(db, packPath: (_) async => null);

    await expectLater(store.hadithPage('p', 0, 10), throwsA(anything));

    await store.importProjection('p', [(1, 'ok')]);

    final page = await store.hadithPage('p', 0, 10);
    expect(page.$1, [(1, 'ok')]);
  });
}
