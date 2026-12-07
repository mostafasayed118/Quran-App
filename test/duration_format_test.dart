// F11 (2026-12-07 audit): the player sheet hand-rolled its mm:ss clock next
// to the shared duration helpers. One helper now owns the media label.
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_yahdi/core/utils/arabic_numbers.dart';

void main() {
  test('formatDurationMs keeps the player clock shape', () {
    expect(formatDurationMs(Duration.zero, arabicIndic: false), '0:00');
    expect(
      formatDurationMs(const Duration(seconds: 5), arabicIndic: false),
      '0:05',
    );
    expect(
      formatDurationMs(const Duration(seconds: 65), arabicIndic: false),
      '1:05',
    );
    expect(
      formatDurationMs(const Duration(seconds: 3599), arabicIndic: false),
      '59:59',
    );
    expect(
      formatDurationMs(const Duration(hours: 1), arabicIndic: false),
      '1:00:00',
    );
    expect(
      formatDurationMs(
        const Duration(hours: 1, minutes: 2, seconds: 5),
        arabicIndic: false,
      ),
      '1:02:05',
    );
  });

  test('a negative position clamps to zero', () {
    expect(
      formatDurationMs(const Duration(seconds: -3), arabicIndic: false),
      '0:00',
    );
  });

  test('arabicIndic converts every digit', () {
    expect(formatDurationMs(const Duration(minutes: 2, seconds: 5)), '٢:٠٥');
  });
}
