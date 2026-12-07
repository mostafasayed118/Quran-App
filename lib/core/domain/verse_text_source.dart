/// Cross-feature seam for the Quran's Unicode Uthmani text.
///
/// The quran feature owns the data source (bundled per-surah assets); other
/// features depend on this port instead of importing `features/quran/data/`.
abstract interface class VerseTextSource {
  /// Ayah number → Unicode Uthmani text for [surahId]. Empty when unavailable.
  Future<Map<int, String>> forSurah(int surahId);

  /// The single ayah's Unicode text, or null when the surah/ayah is absent.
  Future<String?> forAyah(int surahId, int ayah);
}
