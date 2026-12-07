// F10 (2026-12-07 audit): azkar and qada each re-implemented a padded day
// key. One helper now owns it; the unpadded tracker key must not change.
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/utils/date_only.dart';

void main() {
  test('dayKey stays the unpadded persisted shape', () {
    expect(dayKey(DateTime(2026, 1, 5)), '2026-1-5');
    expect(dayKey(DateTime(2026, 11, 26)), '2026-11-26');
  });

  test('paddedDayKey zero-pads month and day', () {
    expect(paddedDayKey(DateTime(2026, 1, 5)), '2026-01-05');
    expect(paddedDayKey(DateTime(2026, 11, 26)), '2026-11-26');
    expect(paddedDayKey(DateTime(2027, 3, 2, 23, 59)), '2027-03-02');
  });
}
