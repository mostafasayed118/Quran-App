import 'ayah_ref.dart';

/// Cross-feature seam for resolving one ayah by its surah position, plus its
/// surah's display names.
///
/// Deliberately separate from [AyahLookup]: that interface is pinned by frozen
/// doubles, so adding members there would break them. Implemented by the
/// quran feature's repository; consumers depend only on this port.
abstract interface class AyahPositionLookup {
  /// The surah with [surahId], or null when unknown.
  Future<SurahRef?> surahRefFor(int surahId);

  /// The ayah at [surahId]/[numberInSurah], or null when absent.
  Future<AyahRef?> ayahRefAt(int surahId, int numberInSurah);
}
