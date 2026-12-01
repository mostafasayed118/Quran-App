/// The Hijri month names the app renders outside the calendar feature.
///
/// The Hijri feature exposes an Arabic-only `monthName` through its port;
/// surfaces that switch language (the dashboard banner) need the name in the
/// language the user is reading, without importing that feature's data layer.
library;

const _arabic = <String>[
  'محرم',
  'صفر',
  'ربيع الأول',
  'ربيع الآخر',
  'جمادى الأولى',
  'جمادى الآخرة',
  'رجب',
  'شعبان',
  'رمضان',
  'شوال',
  'ذو القعدة',
  'ذو الحجة',
];

const _english = <String>[
  'Muharram',
  'Safar',
  'Rabi al-Awwal',
  'Rabi al-Thani',
  'Jumada al-Ula',
  'Jumada al-Akhirah',
  'Rajab',
  "Sha'ban",
  'Ramadan',
  'Shawwal',
  'Dhu al-Qadah',
  'Dhu al-Hijjah',
];

/// The name of Hijri [month] (1–12) in [localeName]; Arabic for `ar`.
///
/// An out-of-range value falls back to the first/last month instead of
/// throwing: a display label must never take the dashboard down.
String hijriMonthName(int month, String localeName) {
  final index = month < 1 ? 0 : (month > 12 ? 11 : month - 1);
  return localeName == 'ar' ? _arabic[index] : _english[index];
}
