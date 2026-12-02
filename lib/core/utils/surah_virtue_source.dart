import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/surah_virtue.dart';
import 'app_log.dart';

/// Loads the verified surah-virtue excerpts from the bundled JSON.
///
/// The list is read once and cached. A missing/corrupt asset degrades to an
/// empty map, so the reader simply shows no virtue card.
class AssetSurahVirtueSource implements SurahVirtueSource {
  /// Creates the source; tests may pass a fake [bundle].
  AssetSurahVirtueSource({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  /// The bundled list path.
  static const assetPath = 'assets/data/surah_virtues.json';

  final AssetBundle _bundle;
  Map<int, SurahVirtue>? _cache;

  @override
  Future<SurahVirtue?> forSurah(int surahId) async {
    final list = await _load();
    return list[surahId];
  }

  Future<Map<int, SurahVirtue>> _load() async {
    final cached = _cache;
    if (cached != null) return cached;
    try {
      final raw = await _bundle.loadString(assetPath);
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return _cache = const <int, SurahVirtue>{};
      }
      final entries = decoded['virtues'];
      if (entries is! List) return _cache = const <int, SurahVirtue>{};
      final parsed = <int, SurahVirtue>{};
      for (final entry in entries) {
        if (entry is! Map) continue;
        final surah = entry['surah'];
        final hadith = entry['hadith'];
        final narratorAr = entry['narratorAr'];
        final narratorEn = entry['narratorEn'];
        final text = entry['text'];
        if (surah is! num ||
            hadith is! num ||
            narratorAr is! String ||
            narratorEn is! String ||
            text is! String ||
            text.isEmpty) {
          continue;
        }
        parsed[surah.toInt()] = SurahVirtue(
          surah: surah.toInt(),
          hadith: hadith.toInt(),
          narratorAr: narratorAr,
          narratorEn: narratorEn,
          text: text,
        );
      }
      return _cache = Map<int, SurahVirtue>.unmodifiable(parsed);
    } on Object catch (error, stackTrace) {
      appLog(
        'surah virtues unavailable',
        name: 'quran_yahdi/reader',
        error: error,
        stackTrace: stackTrace,
      );
      return _cache = const <int, SurahVirtue>{};
    }
  }
}
