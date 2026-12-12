import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/theme/app_theme.dart';
import 'package:quran_yahdi/core/theme/app_type.dart';

void main() {
  test('the display styles use the bundled Amiri face', () {
    expect(AppTheme.display.fontFamily, 'Amiri');
    expect(AppTheme.display.fontSize, AppType.stat);
    expect(AppTheme.display.fontWeight, FontWeight.w700);
    expect(AppTheme.displaySmall.fontFamily, 'Amiri');
    expect(AppTheme.displaySmall.fontSize, AppType.headlineLarge);
    expect(AppTheme.surahTitle.fontFamily, 'Amiri');
  });
}
