/// One curated ayah for the dashboard's daily reflection card.
///
/// The text is the exact Unicode Uthmani text shipped in
/// `assets/quran/uthmani`; the source list is `assets/data/daily_ayat.json`
/// and is owner-approved. The card never composes or paraphrases scripture.
class DailyAyah {
  /// Creates a daily ayah entry.
  const DailyAyah({
    required this.surah,
    required this.ayah,
    required this.surahNameAr,
    required this.surahNameEn,
    required this.text,
  });

  /// The surah id (1..114).
  final int surah;

  /// The ayah number inside [surah].
  final int ayah;

  /// The Arabic surah name from the list.
  final String surahNameAr;

  /// The English surah name from the list.
  final String surahNameEn;

  /// The exact Uthmani text from the shipped Quran assets.
  final String text;
}

/// Cross-feature seam: the dashboard's daily ayah source.
abstract interface class DailyAyahSource {
  /// The ayah for [day], rotated deterministically through the approved list.
  ///
  /// Returns null when the list is missing or unreadable; the dashboard then
  /// hides the card rather than failing.
  Future<DailyAyah?> forDate(DateTime day);
}
