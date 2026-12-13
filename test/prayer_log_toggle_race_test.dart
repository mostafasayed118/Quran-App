import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/features/tracker/data/prayer_log_repository.dart';

import 'support/test_db.dart';

void main() {
  test('two overlapping same-slot toggles cancel out', () async {
    final db = newTestDb();
    final repo = PrayerLogRepository(db);
    final now = DateTime.now();

    final first = repo.togglePrayer(now, PrayerSlot.fajr);
    final second = repo.togglePrayer(now, PrayerSlot.fajr);
    await Future.wait([first, second]);

    expect((await repo.dayView(now)).fajr, isFalse);
  });
}
