import 'package:quran_yahdi/features/prayer/data/prayer_time_service.dart';

/// One prayer-time double for the home and prayer-times suites.
///
/// The default schedule matches the home suite's fixed day; the prayer suite
/// sets [todayResult] when it needs different times. The default next prayer
/// is Fajr on the same day.
class FakePrayerTimeService implements PrayerTimeService {
  List<PrayerChoice>? todayResult;
  PrayerChoice? nextResult;
  bool throwOnNext = false;

  @override
  List<PrayerChoice> today(CityCoordinates c, DateTime dayLocal) =>
      todayResult ??
      [
        PrayerChoice(PrayerName.fajr, DateTime(2026, 3, 16, 4, 45)),
        PrayerChoice(PrayerName.sunrise, DateTime(2026, 3, 16, 6, 10)),
        PrayerChoice(PrayerName.dhuhr, DateTime(2026, 3, 16, 12, 5)),
        PrayerChoice(PrayerName.asr, DateTime(2026, 3, 16, 15, 20)),
        PrayerChoice(PrayerName.maghrib, DateTime(2026, 3, 16, 18, 5)),
        PrayerChoice(PrayerName.isha, DateTime(2026, 3, 16, 19, 35)),
      ];

  @override
  PrayerChoice nextPrayer(CityCoordinates c, DateTime whenLocal) {
    if (throwOnNext) throw StateError('prayer service down');
    return nextResult ??
        PrayerChoice(PrayerName.fajr, DateTime(2026, 3, 16, 4, 45));
  }
}
