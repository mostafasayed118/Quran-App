import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/features/library/data/hadith_bookmark_repository.dart';
import 'package:quran_yahdi/features/library/data/hadith_position_repository.dart';

import 'support/test_db.dart';

void main() {
  test('overlapping bookmark saves for different packs both land', () async {
    final db = newTestDb();
    final repo = HadithBookmarkRepository(db);

    final first = repo.save('pack-a', {1});
    final second = repo.save('pack-b', {2});
    await Future.wait([first, second]);

    expect(await repo.load('pack-a'), {1});
    expect(await repo.load('pack-b'), {2});
  });

  test('overlapping position saves for different packs both land', () async {
    final db = newTestDb();
    final repo = HadithPositionRepository(db);

    final first = repo.save('pack-a', 10);
    final second = repo.save('pack-b', 20);
    await Future.wait([first, second]);

    expect(await repo.load('pack-a'), 10);
    expect(await repo.load('pack-b'), 20);
  });
}
