/// Cross-feature seam for starting a surah's default recitation.
///
/// The recitation feature owns the player; the route table depends on this
/// port instead of the player cubit.
abstract interface class SurahPlayback {
  /// Plays the default reciter's audio for [surahNumber].
  Future<void> playDefaultForSurah(int surahNumber, {String surahName});
}
