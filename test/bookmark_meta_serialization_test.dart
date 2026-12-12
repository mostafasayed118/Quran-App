import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/features/quran/data/bookmark_meta_repository.dart';
import 'package:quran_yahdi/features/quran/domain/bookmark_meta.dart';

import 'support/test_db.dart';

void main() {
  test('removeEntry preserves a concurrent whole-map save', () async {
    final db = newTestDb();
    final repo = BookmarkMetaRepository(db);
    BookmarkMetaEntry entry(String folder) =>
        BookmarkMetaEntry(folder: folder, note: '');

    await repo.save({1: entry('a'), 2: entry('b')});

    final save = repo.save({1: entry('a'), 2: entry('b'), 3: entry('c')});
    final remove = repo.removeEntry(1);
    await Future.wait([save, remove]);

    expect(await repo.load(), {2: entry('b'), 3: entry('c')});
  });
}
