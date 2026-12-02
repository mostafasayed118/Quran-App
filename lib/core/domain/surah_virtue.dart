/// One verified hadith excerpt about a surah's virtue.
///
/// The text is copied verbatim from the cited collection; nothing here is
/// composed or paraphrased. A surah without an entry simply has no card.
class SurahVirtue {
  /// Creates a surah virtue entry.
  const SurahVirtue({
    required this.surah,
    required this.hadith,
    required this.narratorAr,
    required this.narratorEn,
    required this.text,
  });

  /// The surah id (1..114).
  final int surah;

  /// The hadith number inside Sahih al-Bukhari.
  final int hadith;

  /// The narrator, in the genitive form that follows "عن".
  final String narratorAr;

  /// The narrator for the English attribution.
  final String narratorEn;

  /// The exact Arabic excerpt from the hadith.
  final String text;
}

/// Cross-feature seam: the reader's surah-virtue source.
abstract interface class SurahVirtueSource {
  /// The verified virtue for [surahId], or null when none is curated.
  Future<SurahVirtue?> forSurah(int surahId);
}
