/// The domain projection of an ayah: what a feature outside the quran
/// feature needs in order to show an ayah.
///
/// The port ([AyahLookup]) is the seam; this is the vocabulary it speaks in
/// feature code. No drift row crosses the seam — the mapping happens inside
/// the port (see `ayah_lookup.dart`).
class AyahRef {
  /// Creates one ayah reference.
  const AyahRef({
    required this.surahId,
    required this.numberInSurah,
    required this.textUthmani,
    this.juz = 0,
    this.id = 0,
  });

  /// The id of the surah the ayah belongs to.
  final int surahId;

  /// The ayah number inside its surah (1-based).
  final int numberInSurah;

  /// The Uthmani text of the ayah.
  final String textUthmani;

  /// The juz the ayah belongs to (0 when the caller did not need it).
  final int juz;

  /// The global ayah id (0 when the caller did not need it).
  final int id;
}

/// The domain projection of a surah: what a feature outside the quran
/// feature needs in order to name a surah.
class SurahRef {
  /// Creates one surah reference.
  const SurahRef({required this.nameAr, this.nameEn = ''});

  /// The Arabic name of the surah.
  final String nameAr;

  /// The Latin name of the surah, when known.
  final String nameEn;
}
