// F09 (2026-12-07 audit): the four status tones were copied into all twelve
// prayer palettes. They now come from one source per brightness; this pins
// that no palette drifts back to its own hex.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/domain/prayer_name.dart';
import 'package:quran_yahdi/core/theme/prayer_palette.dart';

const _light = (
  success: Color(0xFF14603C),
  warning: Color(0xFF7A4E00),
  error: Color(0xFFB3261E),
  info: Color(0xFF0E7490),
  goldText: Color(0xFF8A5A14),
);

const _dark = (
  success: Color(0xFF6FD3A0),
  warning: Color(0xFFF0B45A),
  error: Color(0xFFFF8A80),
  info: Color(0xFF67E8F9),
  goldText: Color(0xFFE3A53E),
);

void main() {
  test('every palette shares the status tones of its brightness', () {
    for (final name in PrayerName.values) {
      final light = PrayerPalettes.of(name, Brightness.light);
      expect(light.success, _light.success, reason: '$name light success');
      expect(light.warning, _light.warning, reason: '$name light warning');
      expect(light.error, _light.error, reason: '$name light error');
      expect(light.info, _light.info, reason: '$name light info');
      expect(light.goldText, _light.goldText, reason: '$name light goldText');

      final dark = PrayerPalettes.of(name, Brightness.dark);
      expect(dark.success, _dark.success, reason: '$name dark success');
      expect(dark.warning, _dark.warning, reason: '$name dark warning');
      expect(dark.error, _dark.error, reason: '$name dark error');
      expect(dark.info, _dark.info, reason: '$name dark info');
      expect(dark.goldText, _dark.goldText, reason: '$name dark goldText');
    }
  });
}
