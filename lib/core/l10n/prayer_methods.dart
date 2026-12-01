import 'package:quran_yahdi/core/domain/prayer_config.dart';
import 'package:quran_yahdi/l10n/app_localizations.dart';

/// The localized name of a calculation method.
///
/// Shared by the prayer settings screen and the first-run setup so both
/// surfaces name the same method the same way.
String prayerMethodLabel(
  AppLocalizations loc,
  PrayerCalculationMethod method,
) => switch (method) {
  PrayerCalculationMethod.egyptian => loc.methodEgyptian,
  PrayerCalculationMethod.muslimWorldLeague => loc.methodMuslimWorldLeague,
  PrayerCalculationMethod.karachi => loc.methodKarachi,
  PrayerCalculationMethod.ummAlQura => loc.methodUmmAlQura,
  PrayerCalculationMethod.dubai => loc.methodDubai,
  PrayerCalculationMethod.kuwait => loc.methodKuwait,
  PrayerCalculationMethod.qatar => loc.methodQatar,
  PrayerCalculationMethod.turkey => loc.methodTurkey,
  PrayerCalculationMethod.northAmerica => loc.methodNorthAmerica,
};
