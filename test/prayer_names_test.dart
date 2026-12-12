import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_yahdi/core/l10n/prayer_names.dart';
import 'package:quran_yahdi/features/prayer/data/prayer_time_service.dart';
import 'package:quran_yahdi/l10n/app_localizations.dart';

import 'support/host.dart';

void main() {
  testWidgets('PrayerNameLabel maps every prayer to its existing l10n key', (
    tester,
  ) async {
    late AppLocalizations loc;
    await tester.pumpWidget(
      appShell(
        home: Builder(
          builder: (context) {
            loc = AppLocalizations.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(PrayerName.fajr.label(loc), 'فجر');
    expect(PrayerName.sunrise.label(loc), 'شروق');
    expect(PrayerName.dhuhr.label(loc), 'الظهر');
    expect(PrayerName.asr.label(loc), 'العصر');
    expect(PrayerName.maghrib.label(loc), 'المغرب');
    expect(PrayerName.isha.label(loc), 'العشاء');
  });
}
